import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/features/pile/flight/pile_flight.dart';
import 'package:book_shelved/features/pile/scatter/scatter_layout.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:book_shelved/features/pile/scatter/scatter_world.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class ScatterView extends StatefulWidget {
  const new({
    required this.books,
    required this.positions,
    required this.bottomInset,
    super.key,
    this.start,
    this.ageOf = _clean,
    this.landing,
    this.onLandingStarted,
    this.onSettled,
    this.rearranging = false,
    this.onGather,
  });

  static double _clean(Book book) => 0;

  static const floorKey = Key('scatter-floor');

  final List<Book> books;
  final Map<String, ScatterPosition> positions;
  final double bottomInset;
  final Map<String, ScatterPose>? start;
  final double Function(Book book) ageOf;
  final String? landing;
  final VoidCallback? onLandingStarted;
  final ValueChanged<List<ScatterPosition>>? onSettled;
  final bool rearranging;
  final ValueChanged<String>? onGather;

  @override
  State<ScatterView> createState() => _ScatterViewState();
}

class _ScatterViewState extends State<ScatterView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _poses = <String, ScatterPose>{};
  final _appearing = <String>{};
  ScatterWorld? _world;
  Size? _area;
  Duration _last = Duration.zero;
  bool _reduced = false;
  bool _smashImpact = false;
  PileFlight? _flight;

  @override
  void initState() {
    super.initState();
    _landingStarted();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _flight?.detach(_report);
    _flight = PileFlightScope.maybeOf(context)?..report = _report;
  }

  Map<String, ScatterPose> _report() => Map.of(_poses);

  @override
  void didUpdateWidget(ScatterView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _landingStarted();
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

  double get _baseLength =>
      SpineMetrics.baseLengthFor(MediaQuery.sizeOf(context).width);

  double get _floor => _area!.height - widget.bottomInset - AppSizes.hairline;

  Size _sizeOf(Book book) => SpineMetrics.size(book, baseLength: _baseLength);

  ScatterItem _itemOf(Book book) => (id: book.id, size: _sizeOf(book));

  Iterable<Book> get _bottomFirst => widget.books.reversed;

  Iterable<(ScatterPose, Size)> get _heap => [
    for (final book in widget.books)
      if (_poses[book.id] case final pose? when ScatterLayout.isHeap(pose))
        (pose, _sizeOf(book)),
  ];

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
        if (start.containsKey(book.id)) book,
    ].take(AppMotion.smashMaxBodies).toList();
    final falling = {for (final book in onScreen) book.id};
    final heap = ScatterLayout.heap([
      for (final book in _bottomFirst)
        if (!falling.contains(book.id)) _itemOf(book),
    ], top: _floor);
    _poses.addAll(heap);
    _appearing.addAll(heap.keys);
    _smashImpact = true;
    final world = _worldWith(heap: _heap);
    final pivot = Offset(area.width / 2 + _baseLength / 2, _floor);
    for (final book in onScreen) {
      final pose = start[book.id]!;
      final tip = ScatterLayout.tip(book.id, pose, pivot: pivot);
      world.add(
        book.id,
        _sizeOf(book),
        pose,
        velocity: tip.velocity,
        spin: tip.spin,
        layer: ScatterLayout.layer(book.id),
      );
      _poses[book.id] = pose;
    }
    world.arm();
    _run();
  }

  void _settleInGrid() {
    final items = [for (final book in _bottomFirst) _itemOf(book)];
    var grid = _grid(items, besideHeap: false);
    if (grid.length < items.length) grid = _grid(items, besideHeap: true);
    final heap = ScatterLayout.heap([
      for (final item in items)
        if (!grid.containsKey(item.id)) item,
    ], top: _floor);
    _poses
      ..addAll(grid)
      ..addAll(heap);
    _saveAfterFrame();
  }

  Map<String, ScatterPose> _grid(
    List<ScatterItem> items, {
    required bool besideHeap,
  }) => ScatterLayout.grid(
    items,
    area: _area!,
    floor: _floor,
    left: besideHeap
        ? AppMotion.smashHeapReveal + AppMotion.smashGridGap
        : AppMotion.smashGridGap,
    rowHeight: _baseLength * SpineMetrics.maxLengthFactor,
  );

  void _restore() {
    final area = _area!;
    for (final book in _bottomFirst) {
      if (widget.positions[book.id] case final position? when position.y >= 0) {
        _poses[book.id] = ScatterLayout.restored(position, area);
      }
    }
    if (!_reduced) _rebuildWorld();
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
  }

  void _rebuildWorld() {
    final world = _worldWith(heap: _heap);
    for (final book in _bottomFirst) {
      final pose = _poses[book.id];
      if (pose == null || ScatterLayout.isHeap(pose)) continue;
      world.add(
        book.id,
        _sizeOf(book),
        pose,
        layer: ScatterLayout.layer(book.id),
        awake: false,
      );
    }
  }

  ScatterWorld _worldWith({required Iterable<(ScatterPose, Size)> heap}) =>
      _world = ScatterWorld(
        area: _area!,
        floor: _floor,
        heap: ScatterLayout.heapRect(heap, floor: _floor),
        onImpact: _impact,
      );

  void _dropMissing() {
    final missing = [
      for (final book in _bottomFirst)
        if (!_poses.containsKey(book.id)) book,
    ];
    if (missing.isEmpty) return;
    missing.forEach(_dropIn);
    if (_world case final world? when !world.isSettled) {
      _smashImpact = false;
      world.arm();
      _run();
    } else {
      _saveAfterFrame();
    }
  }

  void _dropIn(Book book) {
    final item = _itemOf(book);
    final world = _world;
    if (_reduced) {
      if (_gridSlotFor(item) case final pose?) {
        _appear(book.id, pose);
        return;
      }
    } else if (world != null && world.length < AppMotion.smashMaxBodies) {
      final pose = ScatterLayout.drop(item, area: _area!);
      world.add(book.id, item.size, pose, layer: ScatterLayout.layer(book.id));
      _poses[book.id] = pose;
      return;
    }
    final top = ScatterLayout.heapTop(_heap, floor: _floor);
    _appear(book.id, ScatterLayout.heap([item], top: top)[book.id]!);
  }

  ScatterPose? _gridSlotFor(ScatterItem item) {
    final standing =
        [
          for (final book in widget.books)
            if (_poses[book.id] case final pose?
                when !ScatterLayout.isHeap(pose))
              (book: book, pose: pose),
        ]..sort(
          (a, b) => a.pose.center.dy != b.pose.center.dy
              ? b.pose.center.dy.compareTo(a.pose.center.dy)
              : a.pose.center.dx.compareTo(b.pose.center.dx),
        );
    final grid = _grid([
      for (final entry in standing) _itemOf(entry.book),
      item,
    ], besideHeap: _heap.isNotEmpty);
    return grid[item.id];
  }

  void _appear(String id, ScatterPose pose) {
    _poses[id] = pose;
    _appearing.add(id);
  }

  void _run() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start().ignore();
  }

  void _tick(Duration elapsed) {
    final world = _world;
    if (world == null) return;
    world.advance(elapsed - _last);
    _last = elapsed;
    setState(() {
      for (final id in world.ids) {
        _poses[id] = world.poseOf(id);
      }
    });
    if (world.isSettled) {
      _ticker.stop();
      _save();
    }
  }

  void _impact() {
    final haptics = Haptics.of(context);
    (_smashImpact ? haptics.heavy() : haptics.medium()).ignore();
  }

  void _nudge(DragEndDetails details) {
    final world = _world;
    if (world == null || world.length == 0) return;
    world.nudge(
      details.velocity.pixelsPerSecond.dx * AppMotion.smashNudgeFactor,
    );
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
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _arrange(constraints.biggest);
        final baseLength = _baseLength;
        final floorWidth = baseLength + AppSpacing.of(context).xxxl;
        final heap = [
          for (final book in _bottomFirst)
            if (_poses[book.id] case final pose?
                when ScatterLayout.isHeap(pose))
              book,
        ];
        final heapIds = {for (final book in heap) book.id};
        return GestureDetector(
          onHorizontalDragEnd: _reduced ? null : _nudge,
          behavior: HitTestBehavior.translucent,
          child: Stack(
            children: [
              Positioned(
                left: (constraints.maxWidth - floorWidth) / 2,
                top: _floor,
                width: floorWidth,
                height: AppSizes.hairline,
                child: ColoredBox(
                  key: ScatterView.floorKey,
                  color: AppColors.of(context).borderSubtle,
                ),
              ),
              for (final book in [
                ...heap,
                ..._bottomFirst
                    .where((book) => !heapIds.contains(book.id))
                    .sortedByLayer,
              ])
                if (_poses[book.id] case final pose?)
                  _spine(book, pose, baseLength),
            ],
          ),
        );
      },
    );
  }

  Widget _spine(Book book, ScatterPose pose, double baseLength) {
    final size = _sizeOf(book);
    return Positioned(
      key: ValueKey(book.id),
      left: pose.center.dx - size.width / 2,
      top: pose.center.dy - size.height / 2,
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

class _Appear extends StatelessWidget {
  const new({required this.appear, required this.child});

  final bool appear;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: appear ? 0 : 1, end: 1),
    duration: AppMotion.smashHeapFade,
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
