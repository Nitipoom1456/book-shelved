import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/motion/tilt.dart';
import 'package:book_shelved/features/pile/lagged_spring.dart';
import 'package:material_ui/material_ui.dart';

class PileTurn extends LaggedSpring {
  new({required super.vsync, super.clock, this.onViewers});

  static const double maxRadians = AppMotion.pileTurnMaxDegrees * math.pi / 180;

  final VoidCallback? onViewers;
  final _viewers = <Object>{};
  double _rest = 0;
  double? _dragOffset;

  bool get watched => _viewers.isNotEmpty;

  bool get held => _dragOffset != null;

  void watch(Object viewer) {
    if (_viewers.add(viewer)) onViewers?.call();
  }

  void unwatch(Object viewer) {
    if (_viewers.remove(viewer)) onViewers?.call();
  }

  void tilt(double target) {
    _rest = LaggedSpring.clampUnit(target);
    if (!held) springTo(_rest, AppMotion.springSnappy, velocity);
  }

  void grab() {
    final now = value.clamp(-LaggedSpring.fullLimit, LaggedSpring.fullLimit);
    _dragOffset = LaggedSpring.atanh(now) * AppMotion.pileTurnDragDistance;
  }

  void drag(double delta) {
    final offset = (_dragOffset ?? 0) + delta;
    _dragOffset = offset;
    value = LaggedSpring.tanh(offset / AppMotion.pileTurnDragDistance);
  }

  void release(SpringDescription spring) {
    _dragOffset = null;
    springTo(_rest, spring, velocity);
  }

  void reset() {
    _dragOffset = null;
    _rest = 0;
    jumpTo(0);
  }

  double angleFor({required int row, required int count}) =>
      lagged(count - 1 - row) * maxRadians;
}

class TiltFilter {
  double _angle = 0;
  Duration? _last;

  double get value => LaggedSpring.clampUnit(_angle / PileTurn.maxRadians);

  double add(TiltSample sample) {
    final last = _last;
    _last = sample.at;
    if (last == null) return value;
    final gap = sample.at - last;
    if (gap <= Duration.zero || gap > AppMotion.pileTiltMaxGap) return value;
    final seconds = gap.inMicroseconds / Duration.microsecondsPerSecond;
    final returnSeconds =
        AppMotion.pileTiltReturn.inMicroseconds /
        Duration.microsecondsPerSecond;
    final moved = _angle + sample.rate * AppMotion.pileTiltGain * seconds;
    _angle = (moved * math.exp(-seconds / returnSeconds)).clamp(
      -PileTurn.maxRadians,
      PileTurn.maxRadians,
    );
    return value;
  }

  void reset() {
    _angle = 0;
    _last = null;
  }
}

class PileTurnScope extends InheritedWidget {
  const new({required this.turn, required super.child, super.key});

  final PileTurn turn;

  static PileTurn? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PileTurnScope>()?.turn;

  @override
  bool updateShouldNotify(PileTurnScope oldWidget) => turn != oldWidget.turn;
}
