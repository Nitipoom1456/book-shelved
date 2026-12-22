import 'dart:math' as math;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:book_shelved/features/pile/flight/pile_flight.dart';
import 'package:book_shelved/features/pile/pile_swipe.dart';
import 'package:book_shelved/features/pile/scatter/scatter_camera.dart';
import 'package:book_shelved/features/pile/scatter/scatter_layout.dart';
import 'package:book_shelved/features/pile/scatter/scatter_particles.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:book_shelved/features/pile/scatter/scatter_world.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ScatterView extends StatefulWidget {
  const new({
    required this.books,
    required this.positions,
    required this.bottomInset,
    super.key,
    this.topInset = 0,
    this.start,
    this.ageOf = _clean,
    this.landing,
    this.onLandingStarted,
    this.onSettled,
    this.rearranging = false,
    this.onGather,
    this.sought,
    this.onFound,
  });

  static double _clean(Book book) => 0;

  static const floorKey = Key('scatter-floor');
  static const cameraKey = Key('scatter-camera');
  static const backgroundKey = Key('scatter-background');

  final List<Book> books;
  final Map<String, ScatterPosition> positions;
  final double bottomInset;
  final double topInset;
  final Map<String, ScatterPose>? start;
  final double Function(Book book) ageOf;
  final String? landing;
  final VoidCallback? onLandingStarted;
  final ValueChanged<List<ScatterPosition>>? onSettled;
  final bool rearranging;
  final ValueChanged<String>? onGather;
  final String? sought;
  final ValueChanged<String>? onFound;

  @override
  State<ScatterView> createState() => _ScatterViewState();
}

class _ScatterViewState extends State<ScatterView>
    with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final _cameraMove = AnimationController(
    vsync: this,
    duration: AppMotion.smashFit,
  )..addListener(_followCamera);
  late final _shake = AnimationController(
    vsync: this,
    duration: AppMotion.smashShake,
  );
  final ValueNotifier<ScatterCamera> _camera = ValueNotifier(
    ScatterCamera.home,
  );
  final _particles = ScatterParticles();
  final _poses = <String, ScatterPose>{};
  final _appearing = <String>{};
  ScatterCamera _cameraFrom = ScatterCamera.home;
  ScatterCamera _cameraTo = ScatterCamera.home;
  ScatterWorld? _world;
  Size? _area;
  Duration _last = Duration.zero;
  bool _reduced = false;
  bool _effects = false;
  PileFlight? _flight;
  Map<String, ScatterPose>? _windup;
  Offset _pivot = Offset.zero;
  Duration? _fallAt;
  bool _moved = false;
  bool _fitWhenSettled = false;
  int _hapticsLeft = 0;
  bool _thudLeft = false;
  double _shakeAmplitude = 0;
  ScatterCamera? _gestureFrom;
  Offset _focalFrom = Offset.zero;
  bool _gesturePans = false;
  PileSwipe? _swipe;
  int _pointers = 0;
  Offset? _doubleTapAt;

  @override
  void initState() {
    super.initState();
    _landingStarted();
    _seekAfterFrame();
    _swipe = PileSwipeScope.maybeOf(context)?..keep(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _flight?.detach(_report);
    _flight = PileFlightScope.maybeOf(context)?..report = _report;
  }

  Map<String, ScatterPose> _report() {
    final camera = _camera.value;
    return {
      for (final MapEntry(key: id, value: pose) in _poses.entries)
        id: (center: camera.toScreen(pose.center), angle: pose.angle),
    };
  }

  @override
  void didUpdateWidget(ScatterView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _landingStarted();
    if (widget.sought != oldWidget.sought) _seekAfterFrame();
    if (identical(oldWidget.books, widget.books) || _area == null) return;
    final ids = {for (final book in widget.books) book.id};
    for (final id in _poses.keys.where((id) => !ids.contains(id)).toList()) {
      _poses.remove(id);
      _world?.remove(id);
    }
    _dropMissing();
  }

  void _landingStarted() {
    if (widget.landing == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.onLandingStarted?.call(),
    );
  }

  void _seekAfterFrame() {
    final id = widget.sought;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.sought != id) return;
      _moveCamera(_fit);
      widget.onFound?.call(id);
    });
  }

  double get _baseLength =>
      SpineMetrics.baseLengthFor(MediaQuery.sizeOf(context).width);

  double get _floor => _area!.height - widget.bottomInset - AppSizes.hairline;

  ScatterFrame get _frame =>
      (area: _area!, floor: _floor, top: widget.topInset);

  Size _sizeOf(Book book) => SpineMetrics.size(book, baseLength: _baseLength);

  ScatterItem _itemOf(Book book) => (id: book.id, size: _sizeOf(book));

  Iterable<Book> get _bottomFirst => widget.books.reversed;

  Book? _bookOf(String id) {
    for (final book in widget.books) {
      if (book.id == id) return book;
    }
    return null;
  }

  Rect get _bounds => ScatterLayout.bounds([
    for (final book in widget.books)
      if (_poses[book.id] case final pose?) (pose, _sizeOf(book)),
  ]);

  ScatterCamera get _fit => ScatterCamera.fit(_bounds, _frame);

  void _arrange(Size area) {
    if (_area == area) return;
    final previous = _area;
    _area = area;
    _reduced = AppMotion.reduceMotion(context);
    if (previous != null) {
      _resize(previous);
    } else if (widget.start case final start?) {
      _smash(start);
    } else {
      _restore();
    }
  }

  void _smash(Map<String, ScatterPose> start) {
    if (_reduced) return _settleInGrid();
    final area = _area!;
    final onScreen = [
      for (final book in _bottomFirst)
        if (start[book.id] case final pose?) (book: book, pose: pose),
    ];
    final top = onScreen.fold<double>(
      0,
      (top, entry) =>
          math.min(top, entry.pose.center.dy - _sizeOf(entry.book).height / 2),
    );
    final windup = {
      for (final entry in onScreen) entry.book.id: entry.pose,
      ...ScatterLayout.above(
        [
          for (final book in _bottomFirst)
            if (!start.containsKey(book.id)) _itemOf(book),
        ],
        top: top,
        centerX: area.width / 2,
      ),
    };
    _windup = windup;
    _poses.addAll(windup);
    _pivot = Offset(area.width / 2 + _baseLength / 2, _floor);
    _newWorld();
    _hapticsLeft = AppMotion.smashHapticCap;
    _thudLeft = true;
    _fitWhenSettled = true;
    _particles.reset();
    _run();
  }

  void _launch(Map<String, ScatterPose> start) {
    final world = _world!;
    final angle = ScatterLayout.windup(1);
    var simulated = 0;
    for (final MapEntry(key: id, value: from) in start.entries) {
      final book = _bookOf(id);
      if (book == null) continue;
      final size = _sizeOf(book);
      final cheap = simulated >= AppMotion.smashMaxBodies;
      if (!cheap) simulated++;
      final pose = ScatterLayout.lean(
        cheap ? ScatterLayout.lowered(id, from) : from,
        pivot: _pivot,
        angle: angle,
      );
      final tip = ScatterLayout.tip(id, pose, pivot: _pivot);
      world.add(
        id,
        size,
        pose,
        velocity: tip.velocity,
        spin: tip.spin,
        layer: ScatterLayout.layer(id),
        weight: ScatterLayout.weight(size),
        cheap: cheap,
      );
      _poses[id] = pose;
    }
    world.arm();
    _moved = true;
  }

  void _settleInGrid() {
    _poses.addAll(_grid([for (final book in _bottomFirst) _itemOf(book)]));
    _camera.value = _fit;
    _saveAfterFrame();
  }

  Map<String, ScatterPose> _grid(List<ScatterItem> items) {
    final area = _area!;
    final walls = ScatterLayout.walls(area);
    final rowHeight = _baseLength * SpineMetrics.maxLengthFactor;
    Map<String, ScatterPose> within(double left, double right) =>
        ScatterLayout.grid(
          items,
          left: left,
          right: right,
          floor: _floor,
          rowHeight: rowHeight,
        );
    final screen = within(AppMotion.smashGridGap, area.width);
    final fits = screen.values.every(
      (pose) => pose.center.dy - rowHeight / 2 >= widget.topInset,
    );
    return fits
        ? screen
        : within(walls.left + AppMotion.smashGridGap, walls.right);
  }

  void _restore() {
    final area = _area!;
    for (final book in _bottomFirst) {
      if (widget.positions[book.id] case final position?) {
        _poses[book.id] = ScatterLayout.restored(position, area);
      }
    }
    if (!_reduced) _rebuildWorld();
    _camera.value = _fit;
    _dropMissing();
  }

  void _resize(Size previous) {
    final area = _area!;
    for (final MapEntry(key: id, value: pose) in _poses.entries.toList()) {
      _poses[id] = ScatterLayout.restored(
        ScatterLayout.stored(id, pose, previous),
        area,
      );
    }
    if (!_reduced) _rebuildWorld();
    _cameraMove.stop();
    _camera.value = _fit;
  }

  void _rebuildWorld() {
    final world = _newWorld();
    for (final book in _bottomFirst) {
      final pose = _poses[book.id];
      if (pose == null) continue;
      final size = _sizeOf(book);
      world.add(
        book.id,
        size,
        pose,
        layer: ScatterLayout.layer(book.id),
        awake: false,
        weight: ScatterLayout.weight(size),
        cheap: world.simulated >= AppMotion.smashMaxBodies,
      );
    }
  }

  ScatterWorld _newWorld() => _world = ScatterWorld(
    area: _area!,
    floor: _floor,
    walls: ScatterLayout.walls(_area!),
    onLanding: _landed,
  );

  void _dropMissing() {
    final missing = [
      for (final book in _bottomFirst)
        if (!_poses.containsKey(book.id)) book,
    ];
    if (missing.isEmpty) return;
    missing.forEach(_dropIn);
    if (_world case final world? when !world.isSettled) {
      _hapticsLeft = AppMotion.smashHapticCap;
      _thudLeft = true;
      _moved = true;
      world.arm();
      _run();
    } else {
      _saveAfterFrame();
    }
  }

  void _dropIn(Book book) {
    final item = _itemOf(book);
    final world = _world;
    if (_reduced || world == null) {
      final standing =
          [
            for (final other in widget.books)
              if (_poses[other.id] case final pose?) (book: other, pose: pose),
          ]..sort(
            (a, b) => a.pose.center.dy != b.pose.center.dy
                ? b.pose.center.dy.compareTo(a.pose.center.dy)
                : a.pose.center.dx.compareTo(b.pose.center.dx),
          );
      final slot = _grid([
        for (final entry in standing) _itemOf(entry.book),
        item,
      ])[book.id]!;
      _appear(book.id, slot);
      return;
    }
    final camera = _camera.value;
    final walls = world.walls;
    final topLeft = camera.toWorld(Offset.zero);
    final topRight = camera.toWorld(Offset(_area!.width, 0));
    final pose = ScatterLayout.drop(
      item,
      left: math.max(walls.left, topLeft.dx),
      right: math.min(walls.right, topRight.dx),
      top: topLeft.dy,
    );
    world.add(
      book.id,
      item.size,
      pose,
      layer: ScatterLayout.layer(book.id),
      weight: ScatterLayout.weight(item.size),
      cheap: world.simulated >= AppMotion.smashMaxBodies,
    );
    _poses[book.id] = pose;
  }

  void _appear(String id, ScatterPose pose) {
    _poses[id] = pose;
    _appearing.add(id);
  }

  void _run() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _fallAt = null;
    _ticker.start().ignore();
  }

  void _tick(Duration elapsed) {
    final world = _world;
    if (world == null) return;
    final delta = elapsed - _last;
    _last = elapsed;
    if (_windup case final start?) {
      final progress =
          elapsed.inMicroseconds / AppMotion.smashBuildUp.inMicroseconds;
      if (progress < 1) {
        final angle = ScatterLayout.windup(progress);
        setState(() {
          for (final MapEntry(key: id, value: pose) in start.entries) {
            _poses[id] = ScatterLayout.lean(pose, pivot: _pivot, angle: angle);
          }
        });
        return;
      }
      _windup = null;
      _launch(start);
      _fallAt = elapsed;
    }
    world.advance(delta * _pace(elapsed));
    _particles.advance(delta);
    setState(() {
      for (final id in world.ids) {
        _poses[id] = world.poseOf(id);
      }
    });
    if (!world.isSettled) return;
    if (_moved) {
      _moved = false;
      _save();
      if (_fitWhenSettled) {
        _fitWhenSettled = false;
        _moveCamera(_fit);
      }
    }
    if (_particles.isEmpty) _ticker.stop();
  }

  double _pace(Duration elapsed) {
    final fallAt = _fallAt;
    if (fallAt == null) return 1;
    final since =
        (elapsed - fallAt).inMicroseconds /
        AppMotion.smashSlowStart.inMicroseconds;
    if (since >= 1) return 1;
    return lerpDouble(
      AppMotion.smashSlowFactor,
      1,
      AppMotion.smashSlowCurve.transform(since),
    )!;
  }

  void _landed(Landing landing) {
    final book = _bookOf(landing.id);
    if (!mounted || book == null) return;
    final strength =
        clampDouble(landing.speed / AppMotion.smashImpactFullSpeed, 0, 1) *
        lerpDouble(0.5, 1, ScatterLayout.weight(_sizeOf(book)))!;
    if (_hapticsLeft > 0) {
      _hapticsLeft--;
      final haptics = Haptics.of(context);
      (strength > 2 / 3
              ? haptics.heavy()
              : strength > 1 / 3
              ? haptics.medium()
              : haptics.light())
          .ignore();
    }
    if (_thudLeft) {
      _thudLeft = false;
      context
          .read<Gong>()
          .thud(loudness: lerpDouble(0.4, 1, strength)!)
          .ignore();
    }
    _shakeAmplitude = math.max(
      _shakeAmplitude * (1 - _shake.value),
      strength * AppMotion.smashShakeOffset,
    );
    _shake.forward(from: 0).ignore();
    if (!_effects) return;
    _particles.puff(
      landing.id,
      landing.at,
      age: widget.ageOf(book),
      strength: strength,
    );
    if (strength > 0.4) _particles.flutter(landing.id, landing.at);
  }

  Offset get _shakeOffset {
    if (!_shake.isAnimating) return Offset.zero;
    final t = _shake.value;
    return Offset(
      0,
      _shakeAmplitude *
          math.sin(2 * math.pi * AppMotion.smashShakeCycles * t) *
          (1 - t),
    );
  }

  void _moveCamera(ScatterCamera to) {
    if (_reduced) {
      _cameraMove.stop();
      _camera.value = to;
      return;
    }
    _cameraFrom = _camera.value;
    _cameraTo = to;
    _cameraMove.forward(from: 0).ignore();
  }

  void _followCamera() => _camera.value = ScatterCamera.lerp(
    _cameraFrom,
    _cameraTo,
    AppMotion.smashFitCurve.transform(_cameraMove.value),
  );

  double get _floorOnScreen => _camera.value.toScreen(Offset(0, _floor)).dy;

  void _scaleStarted(ScaleStartDetails details) {
    _cameraMove.stop();
    _fitWhenSettled = false;
    _gestureFrom = _camera.value;
    _focalFrom = details.localFocalPoint;
    _pointers = details.pointerCount;
    _gesturePans = _camera.value.canPan(_bounds, _frame);
  }

  void _scaleUpdated(ScaleUpdateDetails details) {
    final from = _gestureFrom;
    if (from == null) return;
    _pointers = math.max(_pointers, details.pointerCount);
    if (_pointers < 2 && !_gesturePans) return;
    final scale = clampDouble(
      from.scale * details.scale,
      AppMotion.smashMinZoom,
      AppMotion.smashMaxZoom,
    );
    _camera.value = from
        .zoom(
          scale,
          focal: Offset(_focalFrom.dx, from.toScreen(Offset(0, _floor)).dy),
        )
        .shifted(details.localFocalPoint - _focalFrom)
        .clamped(_bounds, _frame);
  }

  void _scaleEnded(ScaleEndDetails details) {
    final pans = _gesturePans;
    final pointers = _pointers;
    _gestureFrom = null;
    _pointers = 0;
    if (pointers == 1 && !pans) _nudge(details.velocity.pixelsPerSecond.dx);
  }

  void _toggleZoom() {
    final at = _doubleTapAt ?? _area!.center(Offset.zero);
    final fit = _fit;
    final camera = _camera.value;
    if ((camera.scale - fit.scale).abs() > _sameZoom) return _moveCamera(fit);
    final target = fit.scale < 1 - _sameZoom ? 1.0 : AppMotion.smashMaxZoom;
    _moveCamera(
      camera
          .zoom(target, focal: Offset(at.dx, _floorOnScreen))
          .clamped(_bounds, _frame),
    );
  }

  static const _sameZoom = 0.01;

  void _nudge(double velocity) {
    final world = _world;
    if (_reduced || world == null || world.length == 0) return;
    world.nudge(velocity * AppMotion.smashNudgeFactor);
    _moved = true;
    _run();
  }

  void _saveAfterFrame() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _save());

  void _save() {
    final area = _area;
    if (!mounted || area == null) return;
    widget.onSettled?.call([
      for (final book in widget.books)
        if (_poses[book.id] case final pose?)
          ScatterLayout.stored(book.id, pose, area),
    ]);
  }

  @override
  void dispose() {
    _flight?.detach(_report);
    _swipe?.drop(context);
    _ticker.dispose();
    _cameraMove.dispose();
    _shake.dispose();
    _camera.dispose();
    _particles.dispose();
    super.dispose();
  }

  Rect get _canvas {
    final area = _area!;
    final walls = ScatterLayout.walls(area);
    const margin = AppMotion.smashFitMargin;
    return Rect.fromLTRB(
      walls.left - margin,
      _floor - area.height / AppMotion.smashMinZoom,
      walls.right + margin,
      area.height,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _arrange(constraints.biggest);
        _effects =
            !_reduced && GlassQualityScope.of(context) == GlassQuality.blur;
        final colors = AppColors.of(context);
        final baseLength = _baseLength;
        final floorWidth = baseLength + AppSpacing.of(context).xxxl;
        final canvas = _canvas;
        return GestureDetector(
          onScaleStart: _scaleStarted,
          onScaleUpdate: _scaleUpdated,
          onScaleEnd: _scaleEnded,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  key: ScatterView.backgroundKey,
                  behavior: HitTestBehavior.opaque,
                  onDoubleTapDown: (details) =>
                      _doubleTapAt = details.localPosition,
                  onDoubleTap: _toggleZoom,
                ),
                ListenableBuilder(
                  listenable: Listenable.merge([_camera, _shake]),
                  builder: (context, child) => Transform(
                    key: ScatterView.cameraKey,
                    transform: _camera.value.shifted(_shakeOffset).matrix,
                    child: child,
                  ),
                  child: _WorldCanvas(
                    rect: canvas,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left:
                              (constraints.maxWidth - floorWidth) / 2 -
                              canvas.left,
                          top: _floor - canvas.top,
                          width: floorWidth,
                          height: AppSizes.hairline,
                          child: IgnorePointer(
                            child: ColoredBox(
                              key: ScatterView.floorKey,
                              color: colors.borderSubtle,
                            ),
                          ),
                        ),
                        for (final book in _bottomFirst.sortedByLayer)
                          if (_poses[book.id] case final pose?)
                            _spine(book, pose, baseLength, canvas.topLeft),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: ScatterParticlesPainter(
                                _particles,
                                origin: canvas.topLeft,
                                dust: colors.spineDust,
                                page: colors.spinePageBlock,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _spine(Book book, ScatterPose pose, double baseLength, Offset origin) {
    final size = _sizeOf(book);
    return Positioned(
      key: ValueKey(book.id),
      left: pose.center.dx - size.width / 2 - origin.dx,
      top: pose.center.dy - size.height / 2 - origin.dy,
      width: size.width,
      height: size.height,
      child: _Appear(
        appear: _appearing.contains(book.id),
        child: PileSpine(
          book: book,
          baseLength: baseLength,
          age: widget.ageOf(book),
          pose: SpineRestPose(rotation: pose.angle, offsetX: 0),
          liftable: !widget.rearranging,
          onTap: widget.rearranging
              ? () => widget.onGather?.call(book.id)
              : null,
        ),
      ),
    );
  }
}

class _WorldCanvas extends SingleChildRenderObjectWidget {
  const new({required this.rect, required super.child});

  final Rect rect;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWorldCanvas(rect);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderWorldCanvas renderObject,
  ) => renderObject.rect = rect;
}

class _RenderWorldCanvas extends RenderProxyBox {
  new(this._rect);

  Rect _rect;

  Rect get rect => _rect;

  set rect(Rect value) {
    if (value == _rect) return;
    _rect = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    child?.layout(BoxConstraints.tight(_rect.size));
    size = constraints.biggest;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child case final child?) {
      context.paintChild(child, offset + _rect.topLeft);
    }
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: _rect.topLeft,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(_rect.left, _rect.top, 0, 1);
}

class _Appear extends StatelessWidget {
  const new({required this.appear, required this.child});

  final bool appear;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: appear ? 0 : 1, end: 1),
    duration: AppMotion.smashAppear,
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: child,
  );
}

extension on Iterable<Book> {
  List<Book> get sortedByLayer => [
    for (var layer = 0; layer < AppMotion.smashLayers; layer++)
      ...where((book) => ScatterLayout.layer(book.id) == layer),
  ];
}
