import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/features/desk/desk_cubit.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

enum DragSource { pile, desk }

enum DeskHover { none, open, full, notBought }

class DragFrame {
  const new({
    required this.book,
    required this.source,
    required this.child,
    required this.size,
    required this.center,
    required this.scale,
    required this.rotation,
    required this.shadow,
    required this.opacity,
    required this.cover,
  });

  final Book book;
  final DragSource source;
  final Widget child;
  final Size size;
  final Offset center;
  final double scale;
  final double rotation;
  final double shadow;
  final double opacity;
  final double cover;
}

typedef _Pose = ({
  Offset center,
  double scale,
  double rotation,
  double shadow,
  double opacity,
});

enum _Phase { dragging, flying }

enum _Flight { home, desk, pile }

class _Lifted {
  const new({
    required this.book,
    required this.source,
    required this.child,
    required this.size,
    required this.home,
    required this.rest,
    required this.grab,
    required this.haptics,
    required this.reduceMotion,
    this.scale = 1,
  });

  final Book book;
  final DragSource source;
  final Widget child;
  final Size size;
  final Offset home;
  final double rest;
  final Offset grab;
  final Haptics haptics;
  final bool reduceMotion;
  final double scale;
}

class DeskDrag extends ChangeNotifier {
  new({required TickerProvider vsync, required this._desk})
    : _lift = AnimationController.unbounded(vsync: vsync),
      _tilt = AnimationController.unbounded(vsync: vsync),
      _flight = AnimationController.unbounded(vsync: vsync),
      _shake = AnimationController(
        vsync: vsync,
        duration: AppMotion.deskShake,
      ) {
    for (final controller in [_lift, _tilt, _flight]) {
      controller.addListener(notifyListeners);
    }
    _flight.addListener(_contact);
  }

  final DeskCubit _desk;
  final AnimationController _lift;
  final AnimationController _tilt;
  final AnimationController _flight;
  final AnimationController _shake;

  final GlobalKey deskKey = GlobalKey(debugLabel: 'desk');
  final LayerLink deskLink = LayerLink();
  final GlobalKey pileKey = GlobalKey(debugLabel: 'pile');
  final List<GlobalKey> deskSlotKeys = List.generate(
    deskCapacity,
    (slot) => GlobalKey(debugLabel: 'desk-slot-$slot'),
  );

  final ValueNotifier<String?> hidden = ValueNotifier(null);
  final ValueNotifier<DeskHover> hover = ValueNotifier(DeskHover.none);

  Animation<double> get shake => _shake;

  _Lifted? _lifted;
  _Phase _phase = _Phase.dragging;
  _Flight _flightKind = _Flight.home;
  Offset _pointer = Offset.zero;
  _Pose? _from;
  _Pose? _to;
  bool _touchedDown = false;
  bool _calmShake = false;
  DeskHover _refused = DeskHover.full;
  int _session = 0;

  bool get isActive => _lifted != null;

  double get deskShakeOffset {
    if (_calmShake || !_shake.isAnimating) return 0;
    return AppMotion.deskShakeOffset *
        math.sin(2 * math.pi * AppMotion.deskShakeCycles * _shake.value);
  }

  DeskHover get refusal => switch (hover.value) {
    DeskHover.full || DeskHover.notBought => hover.value,
    _ when _shake.isAnimating => _refused,
    _ => DeskHover.none,
  };

  DragFrame? get frame {
    final lifted = _lifted;
    if (lifted == null) return null;
    final pose = switch (_phase) {
      _Phase.dragging => _dragPose(lifted),
      _Phase.flying => _lerp(_from!, _to!, _flight.value),
    };
    return DragFrame(
      book: lifted.book,
      source: lifted.source,
      child: lifted.child,
      size: lifted.size,
      center: pose.center,
      scale: pose.scale,
      rotation: pose.rotation,
      shadow: pose.shadow.clamp(0, 1),
      opacity: pose.opacity.clamp(0, 1),
      cover: _flightKind == _Flight.desk && _phase == _Phase.flying
          ? const Interval(
              AppMotion.deskLandCoverFadeStart,
              AppMotion.deskLandCoverFadeEnd,
            ).transform(_flight.value.clamp(0, 1))
          : 0,
    );
  }

  bool lift({
    required Book book,
    required DragSource source,
    required Widget child,
    required Offset center,
    required Size size,
    required double rotation,
    required Offset pointer,
    required Haptics haptics,
    required bool reduceMotion,
    double scale = 1,
  }) {
    if (_lifted != null) return false;
    _session++;
    _lifted = _Lifted(
      book: book,
      source: source,
      child: child,
      size: size,
      home: center,
      rest: rotation,
      grab: center - pointer,
      haptics: haptics,
      reduceMotion: reduceMotion,
      scale: scale,
    );
    _phase = _Phase.dragging;
    _pointer = pointer;
    _flight.stop();
    _tilt.value = 0;
    _lift
      ..value = 0
      ..animateWith(SpringSimulation(_spring(AppMotion.springSnappy), 0, 1, 0));
    hidden.value = book.id;
    haptics.medium().ignore();
    notifyListeners();
    return true;
  }

  void move(Offset pointer, Offset velocity) {
    final lifted = _lifted;
    if (lifted == null || _phase != _Phase.dragging) return;
    _pointer = pointer;
    hover.value = _hoverAt(lifted, pointer);
    if (!lifted.reduceMotion) {
      final tilt =
          (velocity.dx / AppMotion.dragFullTiltVelocity).clamp(-1.0, 1.0) *
          AppMotion.dragMaxTiltDegrees *
          math.pi /
          180;
      _tilt.animateWith(
        SpringSimulation(
          AppMotion.springSnappy,
          _tilt.value,
          tilt,
          _tilt.velocity,
        ),
      );
    }
    notifyListeners();
  }

  void release() {
    final lifted = _lifted;
    if (lifted == null || _phase != _Phase.dragging) return;
    hover.value = DeskHover.none;
    final refusal = _refusalFor(lifted);
    switch ((lifted.source, _zoneAt(_pointer))) {
      case (DragSource.pile, _Zone.desk) when refusal != null:
        rejectDesk(reduceMotion: lifted.reduceMotion, why: refusal);
        _flyHome();
      case (DragSource.pile, _Zone.desk):
        _landOnDesk(lifted);
      case (DragSource.desk, _Zone.pile):
        _sinkIntoPile(lifted);
      case (_, _Zone.desk || _Zone.pile || _Zone.none):
        _flyHome();
    }
  }

  void cancel() {
    if (_lifted == null || _phase != _Phase.dragging) return;
    hover.value = DeskHover.none;
    _flyHome();
  }

  void rejectDesk({
    required bool reduceMotion,
    DeskHover why = DeskHover.full,
  }) {
    _calmShake = reduceMotion;
    _refused = why;
    _shake.forward(from: 0).ignore();
  }

  void _landOnDesk(_Lifted lifted) {
    final slot = _desk.state.books.length;
    final target = slot < deskCapacity ? _rectOf(deskSlotKeys[slot]) : null;
    if (target == null) return _flyHome();
    const coverSize = Size(
      AppSizes.deskCover,
      AppSizes.deskCover / CoverThumbnail.aspectRatio,
    );
    final cover = Rect.fromCenter(
      center: Offset(target.center.dx, target.top + coverSize.height / 2),
      width: coverSize.width,
      height: coverSize.height,
    );
    final session = _session;
    _fly(_Flight.desk, (
      center: cover.center,
      scale: coverSize.height / lifted.size.width,
      rotation: -math.pi / 2,
      shadow: 0,
      opacity: 1,
    ), _spring(AppMotion.springBouncy));
    _desk.startReading(lifted.book).then((result) {
      if (result != DeskMove.moved && session == _session) {
        if (result == DeskMove.deskFull) {
          rejectDesk(reduceMotion: lifted.reduceMotion);
        }
        _flyHome();
      }
    }).ignore();
  }

  void _sinkIntoPile(_Lifted lifted) {
    final from = _dragPose(lifted);
    _desk.putBack(lifted.book.id).ignore();
    _flightKind = _Flight.pile;
    _from = from;
    _to = (
      center: from.center + const Offset(0, AppMotion.deskSinkOffset),
      scale: from.scale,
      rotation: from.rotation,
      shadow: 0,
      opacity: 0,
    );
    _phase = _Phase.flying;
    _flight.value = 0;
    final session = _session;
    _flight
        .animateTo(1, duration: AppMotion.deskSink, curve: AppMotion.exitCurve)
        .whenCompleteOrCancel(() => _land(session));
  }

  void _flyHome() {
    final lifted = _lifted!;
    _fly(_Flight.home, (
      center: lifted.home,
      scale: lifted.scale,
      rotation: lifted.rest,
      shadow: 0,
      opacity: 1,
    ), _spring(AppMotion.springSnappy));
  }

  void _fly(_Flight kind, _Pose to, SpringDescription spring) {
    final current = frame!;
    _from = (
      center: current.center,
      scale: current.scale,
      rotation: current.rotation,
      shadow: current.shadow,
      opacity: current.opacity,
    );
    _to = to;
    _flightKind = kind;
    _phase = _Phase.flying;
    _touchedDown = false;
    _lift.stop();
    _tilt.stop();
    final session = _session;
    _flight
      ..value = 0
      ..animateWith(SpringSimulation(spring, 0, 1, 0))
          .whenCompleteOrCancel(() => _land(session));
    notifyListeners();
  }

  void _contact() {
    if (_touchedDown || _phase != _Phase.flying || _flight.value < 1) return;
    _touchedDown = true;
    if (_flightKind == _Flight.desk) _lifted?.haptics.medium().ignore();
  }

  void _land(int session) {
    if (session != _session || _lifted == null) return;
    if (_flight.isAnimating) return;
    _lifted = null;
    _from = null;
    _to = null;
    hidden.value = null;
    notifyListeners();
  }

  SpringDescription _spring(SpringDescription wanted) =>
      _lifted?.reduceMotion ?? false ? AppMotion.springCalm : wanted;

  _Pose _dragPose(_Lifted lifted) {
    final lift = _lift.value;
    return (
      center: _pointer + lifted.grab,
      scale: lerpDouble(lifted.scale, AppMotion.liftScale, lift)!,
      rotation: lerpDouble(lifted.rest, 0, lift)! + _tilt.value,
      shadow: lift,
      opacity: 1,
    );
  }

  static _Pose _lerp(_Pose a, _Pose b, double t) => (
    center: Offset.lerp(a.center, b.center, t)!,
    scale: lerpDouble(a.scale, b.scale, t)!,
    rotation: lerpDouble(a.rotation, b.rotation, t)!,
    shadow: lerpDouble(a.shadow, b.shadow, t)!,
    opacity: lerpDouble(a.opacity, b.opacity, t)!,
  );

  DeskHover _hoverAt(_Lifted lifted, Offset pointer) {
    if (lifted.source != DragSource.pile) return DeskHover.none;
    if (_zoneAt(pointer) != _Zone.desk) return DeskHover.none;
    return _refusalFor(lifted) ?? DeskHover.open;
  }

  DeskHover? _refusalFor(_Lifted lifted) {
    if (lifted.book.status == BookStatus.wish) return DeskHover.notBought;
    if (_desk.state.full) return DeskHover.full;
    return null;
  }

  _Zone _zoneAt(Offset pointer) {
    if (_rectOf(deskKey)?.contains(pointer) ?? false) return _Zone.desk;
    if (_rectOf(pileKey)?.contains(pointer) ?? false) return _Zone.pile;
    return _Zone.none;
  }

  static Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  @override
  void dispose() {
    _lift.dispose();
    _tilt.dispose();
    _flight.dispose();
    _shake.dispose();
    hidden.dispose();
    hover.dispose();
    super.dispose();
  }
}

enum _Zone { none, desk, pile }

class DeskDragScope extends InheritedWidget {
  const new({required this.drag, required super.child, super.key});

  final DeskDrag drag;

  static DeskDrag of(BuildContext context) {
    final drag = maybeOf(context);
    assert(drag != null, 'No DeskDragScope above this widget');
    return drag!;
  }

  static DeskDrag? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<DeskDragScope>()?.drag;

  @override
  bool updateShouldNotify(DeskDragScope oldWidget) => drag != oldWidget.drag;
}
