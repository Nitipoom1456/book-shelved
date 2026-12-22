import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_ghost.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_decor.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_tree.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/flight/pile_flight.dart';
import 'package:book_shelved/features/pile/landing.dart';
import 'package:book_shelved/features/pile/overflow_layout.dart';
import 'package:book_shelved/features/pile/pile_floor_physics.dart';
import 'package:book_shelved/features/pile/pile_layout.dart';
import 'package:book_shelved/features/pile/pile_shake.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:book_shelved/features/pile/pile_swipe.dart';
import 'package:book_shelved/features/pile/pile_turn.dart';
import 'package:book_shelved/features/pile/scatter/scatter_layout.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:book_shelved/features/pile/widgets/focus_label.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:book_shelved/features/pile/zoom/pile_zoom.dart';
import 'package:book_shelved/features/pile/zoom/two_finger_recognizer.dart';
import 'package:book_shelved/features/pile/zoom/zoom_box.dart';
import 'package:book_shelved/features/splash/splash_reveal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

class PileView extends StatefulWidget {
  const new({
    required this.books,
    required this.bottomInset,
    super.key,
    this.ageOf = _clean,
    this.daysOf = _fresh,
    this.landing,
    this.landingBought = false,
    this.onLandingStarted,
    this.smashing = false,
    this.onSmash,
    this.floor = const [],
    this.floorPositions = const {},
    this.spilled = const [],
    this.onLanded,
    this.rearranging = false,
    this.onMoved,
    this.onGather,
    this.topInset = 0,
    this.sought,
    this.onFound,
  });

  static double _clean(Book book) => 0;

  static int _fresh(Book book) => 0;

  static const scrollKey = Key('pile-scroll');
  static const floorKey = Key('pile-floor');
  static const zoomBackgroundKey = Key('pile-zoom-background');

  final List<Book> books;
  final double bottomInset;
  final double Function(Book book) ageOf;
  final int Function(Book book) daysOf;
  final String? landing;
  final bool landingBought;
  final VoidCallback? onLandingStarted;
  final bool smashing;
  final ValueChanged<Map<String, ScatterPose>>? onSmash;
  final List<Book> floor;
  final Map<String, ScatterPosition> floorPositions;
  final List<Book> spilled;
  final ValueChanged<String>? onLanded;
  final bool rearranging;
  final void Function(String bookId, int index)? onMoved;
  final ValueChanged<String>? onGather;
  final double topInset;
  final String? sought;
  final ValueChanged<String>? onFound;

  @override
  State<PileView> createState() => _PileViewState();
}

typedef _Row = ({Book book, _Gap? gap});

class _Gap {
  new(this.book, this.index, this.controller);

  final Book book;
  final int index;
  final AnimationController controller;
}

class _PileViewState extends State<PileView>
    with TickerProviderStateMixin
    implements PileSwipeFollower {
  late final _sway = PileSway(vsync: this);
  late final _squash = AnimationController.unbounded(vsync: this);
  late final _physics = PileFloorPhysics(
    floor: () => _landsAt,
    onFloor: _hitFloor,
    parent: const AlwaysScrollableScrollPhysics(),
  );
  double _landsAt = 0;
  final _focused = ValueNotifier<Book?>(null);
  ScrollController? _scroll;
  Duration? _lastTick;
  Landing? _landing;
  final _gaps = <String, _Gap>{};
  late List<_Row> _rows = _rowsOf(widget.books);
  PileFlight? _flight;
  SplashReveal? _reveal;
  bool _splashLanded = false;
  late final _wiggle = AnimationController(
    vsync: this,
    duration: AppMotion.rearrangeJigglePeriod,
  );
  late final _zoomMotion = AnimationController.unbounded(vsync: this)
    ..addListener(_zoomMoved);
  PileZoom? _zoom;
  double _scale = 1;
  double _hidden = 0;
  double _pinchFrom = 1;
  ({double scale, PileLayout layout})? _laid;
  PileSwipe? _swipe;
  PileTurn? _turn;
  PileShake? _shake;
  bool _swaying = false;

  @override
  void initState() {
    super.initState();
    _swipe = PileSwipeScope.maybeOf(context)?..follow(this);
    _turn = PileTurnScope.maybeOf(context);
    _shake = PileShakeScope.maybeOf(context)?..addListener(_shaken);
    _keepSwipes();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(_prepareLanding);
    });
    if (widget.smashing) _smashAfterFrame();
    _seekAfterFrame();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _flight?.detach(_poses);
    _flight = PileFlightScope.maybeOf(context)?..report = _poses;
    final reveal = SplashRevealScope.maybeOf(context);
    if (reveal != _reveal) {
      _reveal?.removeListener(_revealed);
      _reveal = reveal?..addListener(_revealed);
    }
    _wiggleWhileRearranging();
    _zoom = PileZoomScope.maybeOf(context);
  }

  bool get _revealing => _reveal?.done == false;

  void _revealed() {
    final reveal = _reveal!;
    if (reveal.done) {
      reveal.removeListener(_revealed);
      setState(() {});
      return;
    }
    if (_splashLanded || !reveal.landed || !reveal.timeline.grows) return;
    _splashLanded = true;
    _sway.nudge(
      row: 0,
      impulse: AppMotion.landingWobbleImpulse * AppMotion.splashLandWobble,
    );
  }

  void _wiggleWhileRearranging() {
    if (widget.rearranging && !AppMotion.reduceMotion(context)) {
      if (!_wiggle.isAnimating) _wiggle.repeat().ignore();
    } else {
      _wiggle.stop();
    }
  }

  @override
  void didUpdateWidget(PileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _keepSwipes();
    _wiggleWhileRearranging();
    if (widget.smashing && !oldWidget.smashing) _smashAfterFrame();
    if (widget.sought != oldWidget.sought) _seekAfterFrame();
    if (identical(oldWidget.books, widget.books)) return;
    final ids = {for (final book in widget.books) book.id};
    for (final id in _gaps.keys.where(ids.contains).toList()) {
      _gaps.remove(id)!.controller.dispose();
    }
    for (final (index, book) in oldWidget.books.indexed) {
      if (!ids.contains(book.id) && !_gaps.containsKey(book.id)) {
        _collapse(book, index);
      }
    }
    _rows = _rowsOf(widget.books);
    _prepareLanding();
  }

  void _collapse(Book book, int index) {
    final controller = AnimationController.unbounded(vsync: this)
      ..addListener(_gapMoved);
    _gaps[book.id] = _Gap(book, index, controller);
    (AppMotion.reduceMotion(context)
            ? controller.animateTo(
                1,
                duration: AppMotion.pileCollapseReduced,
                curve: AppMotion.standardCurve,
              )
            : controller.animateWith(
                SpringSimulation(AppMotion.springSoft, 0, 1, 0),
              ))
        .whenCompleteOrCancel(() => _closed(book.id, controller));
  }

  void _closed(String id, AnimationController controller) {
    if (_gaps[id]?.controller != controller) return;
    _gaps.remove(id);
    controller.dispose();
    if (mounted) setState(() => _rows = _rowsOf(widget.books));
  }

  void _gapMoved() => setState(() {});

  List<_Row> _rowsOf(List<Book> books) {
    final rows = <_Row>[for (final book in books) (book: book, gap: null)];
    final gaps = _gaps.entries.toList()
      ..sort((a, b) => a.value.index.compareTo(b.value.index));
    for (final gap in gaps.map((entry) => entry.value)) {
      rows.insert(math.min(gap.index, rows.length), (book: gap.book, gap: gap));
    }
    return rows;
  }

  static ValueKey<String> _keyOf(_Row row) => switch (row.gap) {
    null => ValueKey(row.book.id),
    _ => ValueKey('gap/${row.book.id}'),
  };

  double _extentOf(_Row row) {
    final thickness = _thicknessOf(row.book);
    if (row.gap case final gap?) {
      return thickness * (1 - gap.controller.value).clamp(0.0, 1.0);
    }
    if (_landing case final landing? when landing.bookId == row.book.id) {
      return math.max(precisionErrorTolerance, thickness * landing.open.value);
    }
    return thickness;
  }

  double get _restingGap =>
      math.max(
        AppSpacing.of(context).xl,
        ChristmasDecor.on(context) ? ChristmasTreeRow.headroom : 0,
      ) +
      widget.topInset;

  PileLayout _layoutFor(double viewport) {
    final restingGap = _restingGap / _scale;
    return PileLayout(
      extents: [for (final row in _rows) _extentOf(row)],
      viewport: viewport,
      bottomInset: widget.bottomInset / _scale,
      restingGap: restingGap,
      focusLine: _hidden == 0
          ? null
          : lerpDouble(viewport / 2, restingGap, _hidden),
    );
  }

  Size get _area => context.size! / _scale;

  double _fitNow() {
    final zoom = _zoom;
    final box = context.size;
    if (zoom == null || box == null) return 1;
    final pile =
        _rows.fold<double>(0, (total, row) => total + _extentOf(row)) +
        AppSizes.hairline;
    final room =
        box.height +
        zoom.room * (1 - zoom.hidden) -
        widget.bottomInset -
        _restingGap;
    return clampDouble(room / pile, precisionErrorTolerance, 1);
  }

  void _stopScroll() {
    final scroll = _scroll;
    if (scroll != null && scroll.hasClients) {
      scroll.position.jumpTo(scroll.position.pixels);
    }
  }

  void _zoomMoved() => _zoom?.scale = _zoomMotion.value;

  void _zoomTo(double target) {
    final zoom = _zoom;
    if (zoom == null) return;
    _stopScroll();
    _zoomMotion
      ..stop()
      ..value = zoom.scale;
    _zoomMotion
        .animateWith(
          SpringSimulation(
            AppMotion.spring(context, AppMotion.springSoft),
            zoom.scale,
            target,
            0,
          ),
        )
        .then((_) => _zoom?.scale = target)
        .ignore();
  }

  void _toggleZoom() {
    final zoom = _zoom;
    if (zoom == null) return;
    final fit = zoom.fit = _fitNow();
    final atHome = (zoom.scale - 1).abs() < AppMotion.pileZoomSnap;
    _zoomTo(switch (atHome) {
      false => 1,
      true when fit < 1 - AppMotion.pileZoomSnap => fit,
      true => AppMotion.pileMaxZoom,
    });
  }

  void _pinchStarted() {
    final zoom = _zoom;
    if (zoom == null) return;
    _zoomMotion.stop();
    _stopScroll();
    zoom.fit = _fitNow();
    _pinchFrom = zoom.scale;
  }

  void _pinched(double ratio) {
    final zoom = _zoom;
    if (zoom == null) return;
    final wanted = _pinchFrom * ratio;
    final held = clampDouble(wanted, zoom.fit, AppMotion.pileMaxZoom);
    zoom.scale = AppMotion.reduceMotion(context)
        ? held
        : held + (wanted - held) * AppMotion.pileZoomRubber;
  }

  void _pinchEnded() {
    final zoom = _zoom;
    if (zoom == null) return;
    final held = clampDouble(zoom.scale, zoom.fit, AppMotion.pileMaxZoom);
    if ((held - 1).abs() < AppMotion.pileZoomSnap) return _zoomTo(1);
    if (held != zoom.scale) _zoomTo(held);
  }

  void _unzoom() {
    _zoomMotion.stop();
    _zoom?.reset();
    _turn?.reset();
  }

  void _turnStarted() => _turn?.grab();

  void _turned(double delta) => _turn?.drag(delta / _scale);

  void _turnEnded() =>
      _turn?.release(AppMotion.spring(context, AppMotion.springWobble));

  void _refocus() {
    final scroll = _scroll;
    if (!mounted || scroll == null || !scroll.hasClients) return;
    final position = scroll.position;
    final rows = _rows;
    final current = rows.indexWhere(
      (row) => row.gap == null && row.book.id == _focused.value?.id,
    );
    final row = _layoutFor(position.viewportDimension).focusedRow(
      offset: position.pixels,
      current: current < 0 ? null : current,
      focusable: (row) => rows[row].gap == null && !_inFlight(rows[row].book),
    );
    final book = row == null ? null : rows[row].book;
    final previous = _focused.value;
    if (previous != null && book != null && previous.id != book.id) _tick();
    if (row != null && book?.id != previous?.id) _precacheAround(rows, row);
    _focused.value = book;
  }

  void _precacheAround(List<_Row> rows, int row) {
    for (var i = row - 1; i <= row + 1; i++) {
      if (i < 0 || i >= rows.length || rows[i].gap != null) continue;
      final book = rows[i].book;
      CoverThumbnail.precache(
        context,
        width: AppSizes.coverDetail,
        coverUrl: book.coverUrl,
        coverPath: book.coverPath,
      ).ignore();
    }
  }

  void _tick() {
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final last = _lastTick;
    if (last != null && now - last < AppMotion.focusHapticInterval) return;
    _lastTick = now;
    Haptics.of(context).selection().ignore();
  }

  bool _inFlight(Book book) {
    final landing = _landing;
    return landing != null && !landing.landed && landing.bookId == book.id;
  }

  int _rowOf(Landing landing) => _rows.indexWhere(
    (row) => row.gap == null && row.book.id == landing.bookId,
  );

  void _prepareLanding() {
    final current = _landing;
    if (current != null && !widget.books.any((b) => b.id == current.bookId)) {
      _landing = null;
      current.dispose();
    }
    final id = widget.landing;
    if (id == null || _landing?.bookId == id) return;
    if (!widget.books.any((book) => book.id == id)) return;
    _landing?.dispose();
    final landing = Landing(
      bookId: id,
      vsync: this,
      reduced: AppMotion.reduceMotion(context),
      bought: widget.landingBought,
    );
    _landing = landing;
    WidgetsBinding.instance.addPostFrameCallback((_) => _land(landing));
  }

  bool _current(Landing landing) => mounted && _landing == landing;

  static Future<bool> _run(TickerFuture future) async {
    try {
      await future.orCancel;
      return true;
    } on TickerCanceled {
      return false;
    }
  }

  Future<void> _land(Landing landing) async {
    if (!_current(landing)) return;
    if (_zoom?.zoomed ?? false) {
      _unzoom();
      await SchedulerBinding.instance.endOfFrame;
      if (!_current(landing)) return;
    }
    widget.onLandingStarted?.call();
    await _bringIntoView(landing);
    if (!_current(landing)) return;
    final position = _scroll!.position;
    final layout = _layoutFor(position.viewportDimension);
    final row = _rowOf(landing);
    if (row < 0) return;
    final thickness = _thicknessOf(_rows[row].book);
    landing
      ..top = layout.top
      ..extent = layout.extents[row]
      ..fallFrom =
          -(layout.screenY(layout.rowTop(row), position.pixels) +
              AppMotion.landingFallHeight +
              thickness / 2);
    setState(() => landing.falling = true);
    if (!landing.reduced) {
      landing.open.addListener(() => _opened(landing));
      landing.startOpening().ignore();
    }
    if (!await _run(landing.startFalling())) return;
    if (_current(landing)) _contact(landing);
  }

  Future<void> _bringIntoView(Landing landing) async {
    final scroll = _scroll;
    final row = _rowOf(landing);
    if (scroll == null || !scroll.hasClients || row < 0) return;
    final position = scroll.position;
    final layout = _layoutFor(position.viewportDimension);
    final thickness = _thicknessOf(_rows[row].book);
    final bottom = layout.rowTop(row) + layout.extents[row];
    final screenBottom = layout.screenY(bottom, position.pixels);
    if (screenBottom - thickness >= 0 && screenBottom <= layout.floor) {
      return;
    }
    final target = layout
        .offsetFor(bottom - thickness / 2)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (landing.reduced) {
      position.jumpTo(target);
      return;
    }
    await position.animateTo(
      target,
      duration: AppMotion.landingCamera,
      curve: AppMotion.landingCameraCurve,
    );
  }

  void _seekAfterFrame() {
    final id = widget.sought;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _seek(id).ignore());
  }

  bool _seeking(String id) =>
      mounted && widget.sought == id && (_scroll?.hasClients ?? false);

  Future<void> _seek(String id) async {
    if (_seeking(id) && (_zoom?.zoomed ?? false)) {
      _unzoom();
      await SchedulerBinding.instance.endOfFrame;
    }
    if (!mounted || !_seeking(id)) return;
    final position = _scroll!.position;
    final layout = _layoutFor(position.viewportDimension);
    final row = _rows.indexWhere((row) => row.gap == null && row.book.id == id);
    final target =
        (row < 0
                ? layout.landsAt
                : layout.offsetFor(
                    layout.rowTop(row) + layout.extents[row] / 2,
                  ))
            .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (AppMotion.reduceMotion(context)) {
      position.jumpTo(target);
    } else {
      await position.animateTo(
        target,
        duration: AppMotion.landingCamera,
        curve: AppMotion.landingCameraCurve,
      );
    }
    if (_seeking(id)) widget.onFound?.call(id);
  }

  void _opened(Landing landing) {
    final scroll = _scroll;
    if (!_current(landing) || scroll == null || !scroll.hasClients) return;
    final position = scroll.position;
    final layout = _layoutFor(position.viewportDimension);
    final row = _rowOf(landing);
    final extent = row < 0 ? 0.0 : layout.extents[row];
    final shift = (layout.top - landing.top) + (extent - landing.extent);
    landing
      ..top = layout.top
      ..extent = extent;
    if (shift != 0) position.correctPixels(position.pixels + shift);
    setState(() {});
  }

  void _contact(Landing landing) {
    setState(() => landing.landed = true);
    _lastTick = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    Haptics.of(context).medium().ignore();
    _refocus();
    if (landing.reduced) {
      _finish(landing);
      return;
    }
    final row = _rowOf(landing);
    if (row >= 0) {
      _sway.nudge(
        row: row,
        impulse: landing.side * AppMotion.landingWobbleImpulse,
      );
    }
    Future.wait(landing.settle().map(_run)).then((settled) {
      if (settled.every((done) => done)) _finish(landing);
    }).ignore();
  }

  void _finish(Landing landing) {
    if (!_current(landing)) return;
    setState(() => _landing = null);
    landing.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLanded?.call(landing.bookId);
    });
  }

  void _smashAfterFrame() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _smash());

  void _smash() {
    final onSmash = widget.onSmash;
    final scroll = _scroll;
    if (!mounted || onSmash == null) return;
    if (scroll == null || !scroll.hasClients) return onSmash(const {});
    final position = scroll.position;
    final layout = _layoutFor(position.viewportDimension);
    final width = _area.width;
    final scale = _scale;
    final reduceMotion = AppMotion.reduceMotion(context);
    final rows = _rows;
    final poses = <String, ScatterPose>{};
    for (final (row, entry) in rows.indexed) {
      final top = layout.screenY(layout.rowTop(row), position.pixels);
      final extent = layout.extents[row];
      final onScreen = top + extent > 0 && top < position.viewportDimension;
      if (entry.gap != null || !onScreen) continue;
      final pose = _poseOn(
        entry.book,
        row: row,
        count: rows.length,
        center: Offset(width / 2, top + extent / 2),
        swaying: !reduceMotion,
      );
      poses[entry.book.id] = (center: pose.center * scale, angle: pose.angle);
    }
    _unzoom();
    onSmash(poses);
  }

  Map<String, ScatterPose> _poses() {
    final scroll = _scroll;
    if (!mounted || scroll == null || !scroll.hasClients) return const {};
    final position = scroll.position;
    final layout = _layoutFor(position.viewportDimension);
    final area = _area;
    final swaying = !AppMotion.reduceMotion(context) && !widget.rearranging;
    final rows = _rows;
    final scale = _scale;
    final poses = {
      for (final (row, entry) in rows.indexed)
        if (entry.gap == null)
          entry.book.id: _poseOn(
            entry.book,
            row: row,
            count: rows.length,
            center: Offset(
              area.width / 2,
              layout.screenY(layout.rowTop(row), position.pixels) +
                  layout.extents[row] / 2,
            ),
            swaying: swaying,
          ),
      for (final book in widget.floor)
        if (widget.floorPositions[book.id] case final position?)
          book.id: _floorPose(
            book,
            position,
            area,
            floorTop: layout.screenY(
              layout.top + layout.pileExtent,
              scroll.offset,
            ),
          ),
      ..._spilledPoses(
        area,
        floorTop: layout.screenY(layout.top + layout.pileExtent, scroll.offset),
      ),
    };
    if (scale == 1) return poses;
    return {
      for (final MapEntry(key: id, value: pose) in poses.entries)
        id: (center: pose.center * scale, angle: pose.angle),
    };
  }

  Map<String, ScatterPose> _spilledPoses(
    Size area, {
    required double floorTop,
  }) {
    final baseLength = _baseLength;
    final unzoomed = _unzoomed(area);
    final shift = (area.width - unzoomed.width) / 2;
    final poses = OverflowLayout.beside(
      [
        for (final book in widget.spilled)
          (id: book.id, size: SpineMetrics.size(book, baseLength: baseLength)),
      ],
      width: unzoomed.width,
      floor: floorTop,
      pileHalfWidth: _halfWidth + AppMotion.restMaxOffset,
      gap: AppSpacing.of(context).xs,
    );
    if (shift == 0) return poses;
    return {
      for (final MapEntry(key: id, value: pose) in poses.entries)
        id: (center: pose.center + Offset(shift, 0), angle: pose.angle),
    };
  }

  Size _unzoomed(Size area) {
    final box = area * _scale;
    return Size(box.width, box.height - (_zoom?.room ?? 0) * _hidden);
  }

  ScatterPose _floorPose(
    Book book,
    ScatterPosition position,
    Size area, {
    required double floorTop,
  }) {
    final unzoomed = _unzoomed(area);
    final pose = ScatterLayout.restored(position, unzoomed);
    final scatterFloor =
        unzoomed.height - widget.bottomInset - AppSizes.hairline;
    final size = SpineMetrics.size(book, baseLength: _baseLength);
    final half = ScatterLayout.bounds([(pose, size)]).width / 2;
    final x = clampDouble(
      pose.center.dx,
      half,
      math.max(half, unzoomed.width - half),
    );
    return (
      center: Offset(
        x + (area.width - unzoomed.width) / 2,
        pose.center.dy + floorTop - scatterFloor,
      ),
      angle: pose.angle,
    );
  }

  void _reordered(int from, int to) {
    final onMoved = widget.onMoved;
    if (onMoved == null) return;
    final rows = [..._rows];
    final moving = rows.removeAt(from);
    if (moving.gap != null) return;
    rows.insert(to, moving);
    final stack = [
      for (final row in rows)
        if (row.gap == null) row.book.id,
    ];
    onMoved(moving.book.id, stack.indexOf(moving.book.id));
  }

  ScatterPose _poseOn(
    Book book, {
    required int row,
    required int count,
    required Offset center,
    required bool swaying,
  }) {
    final rest = SpineRestPose.of(book.id);
    final pose = swaying ? _sway.poseFor(rest, row: row, count: count) : rest;
    return (center: center + Offset(pose.offsetX, 0), angle: pose.rotation);
  }

  void _keepSwipes() {
    if (widget.rearranging) {
      _swipe?.pause(this);
      _turn?.unwatch(this);
    } else {
      _swipe?.resume(this);
      _turn?.watch(this);
    }
  }

  @override
  void grab(Offset position) {
    final scroll = _scroll;
    final box = context.findRenderObject();
    if (!_swaying || scroll == null || !scroll.hasClients) return;
    if (box is! RenderBox) return;
    final local = box.globalToLocal(position) / _scale;
    final layout = _layoutFor(scroll.position.viewportDimension);
    _sway.grab(row: layout.rowAt(layout.pileY(local.dy, scroll.offset)));
  }

  @override
  void drag(double delta) {
    if (_swaying) _sway.drag(delta / _scale);
  }

  @override
  void release(double velocity) {
    if (_swaying) _sway.release(velocity / _scale);
  }

  @override
  void dispose() {
    _swipe
      ?..unfollow(this)
      ..resume(this);
    _turn?.unwatch(this);
    _shake?.removeListener(_shaken);
    for (final gap in _gaps.values) {
      gap.controller.dispose();
    }
    _gaps.clear();
    _flight?.detach(_poses);
    _reveal?.removeListener(_revealed);
    _wiggle.dispose();
    _zoomMotion.dispose();
    _squash.dispose();
    _sway.dispose();
    _scroll?.dispose();
    _focused.dispose();
    _landing?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocus());
    final zoom = widget.rearranging ? null : _zoom;
    _scale = zoom?.scale ?? 1;
    _hidden = zoom?.hidden ?? 0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = _scale;
        final area = constraints.biggest / scale;
        final layout = _layoutFor(area.height);
        final scroll = _scroll ??= ScrollController(
          initialScrollOffset: layout.restingOffset,
        )..addListener(_refocus);
        _keepFocusOnLine(scroll, layout, area.height);
        _landsAt = layout.landsAt;
        final calm = AppMotion.reduceMotion(context) || widget.rearranging;
        final sway = calm ? null : _sway;
        _swaying = sway != null;
        final pile = AnimatedBuilder(
          animation: _squash,
          builder: (context, child) => Transform(
            transform: Matrix4.diagonal3Values(1, 1 + _squash.value, 1),
            origin: Offset(0, layout.floor),
            child: child,
          ),
          child: _pile(
            layout,
            scroll,
            sway: sway,
            focus: calm || _revealing ? null : _focused,
          ),
        );
        final view = Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: PileView.zoomBackgroundKey,
                behavior: HitTestBehavior.opaque,
                onDoubleTap: zoom == null ? null : _toggleZoom,
              ),
            ),
            Positioned.fill(
              child: ZoomBox(
                scale: scale,
                child: Stack(
                  children: [
                    if (widget.floor.isNotEmpty || widget.spilled.isNotEmpty)
                      Positioned.fill(child: _floorLayer(layout, scroll, area)),
                    pile,
                  ],
                ),
              ),
            ),
            if (!widget.rearranging)
              ListenableBuilder(
                listenable: scroll,
                builder: (context, child) => Positioned(
                  left: 0,
                  right: 0,
                  top: layout.lineAt(_offsetOf(scroll, layout)) * scale,
                  child: FractionalTranslation(
                    translation: const Offset(0, -0.5),
                    child: child,
                  ),
                ),
                child: SplashChrome(
                  child: FocusLabel(
                    focus: _focused,
                    daysOf: widget.daysOf,
                    lifted: DeskDragScope.maybeOf(context)?.hidden,
                  ),
                ),
              ),
          ],
        );
        return RawGestureDetector(
          gestures: {
            if (zoom != null)
              TwoFingerGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    TwoFingerGestureRecognizer
                  >(
                    TwoFingerGestureRecognizer.new,
                    (fingers) => fingers
                      ..onStart = _pinchStarted
                      ..onUpdate = _pinched
                      ..onEnd = _pinchEnded
                      ..onTurnStart = _turnStarted
                      ..onTurn = _turned
                      ..onTurnEnd = _turnEnded,
                  ),
          },
          child: view,
        );
      },
    );
  }

  void _keepFocusOnLine(
    ScrollController scroll,
    PileLayout layout,
    double viewport,
  ) {
    final laid = _laid;
    _laid = (scale: _scale, layout: layout);
    if (laid == null || laid.scale == _scale || !scroll.hasClients) return;
    final position = scroll.position;
    final onLine = position.pixels + laid.layout.lineStart - laid.layout.top;
    position.correctPixels(
      clampDouble(
        layout.top + onLine - layout.lineStart,
        0,
        math.max(0, layout.contentExtent - viewport),
      ),
    );
  }

  static double _offsetOf(ScrollController scroll, PileLayout layout) =>
      scroll.hasClients ? scroll.offset : layout.restingOffset;

  bool _nudgeBottom(double impulse) {
    final rows = _rows;
    if (AppMotion.reduceMotion(context) || widget.rearranging || rows.isEmpty) {
      return false;
    }
    final bottom = rows.length - 1;
    final side = SpineRestPose.of(rows[bottom].book.id).rotation < 0 ? -1 : 1;
    _sway.nudge(row: bottom, impulse: side * impulse);
    return true;
  }

  void _shaken() {
    final shake = _shake;
    if (!mounted || shake == null) return;
    _nudgeBottom(shake.strength * AppMotion.shakeWobbleImpulse);
  }

  void _hitFloor(double velocity) {
    if (!mounted || velocity < AppMotion.floorShakeMinVelocity) return;
    final strength = (velocity / AppMotion.floorShakeFullVelocity).clamp(
      0.0,
      1.0,
    );
    final haptics = Haptics.of(context);
    (switch ((strength * 3).ceil()) {
      <= 1 => haptics.light(),
      2 => haptics.medium(),
      _ => haptics.heavy(),
    }).ignore();
    if (!_nudgeBottom(strength * AppMotion.floorShakeImpulse)) return;
    _squash.animateWith(
      SpringSimulation(
        AppMotion.springBouncy,
        _squash.value,
        0,
        -AppMotion.impulseForPeak(
          AppMotion.springBouncy,
          AppMotion.floorSquashPeak * strength,
        ),
      ),
    );
  }

  double get _baseLength =>
      SpineMetrics.baseLengthFor(MediaQuery.sizeOf(context).width);

  double _thicknessOf(Book book) =>
      SpineMetrics.thickness(book, baseLength: _baseLength);

  double get _halfWidth => widget.books.fold(
    0,
    (widest, book) => math.max(
      widest,
      SpineMetrics.length(book, baseLength: _baseLength) / 2,
    ),
  );

  Widget _floorLayer(PileLayout layout, ScrollController scroll, Size area) {
    final baseLength = _baseLength;
    return ListenableBuilder(
      listenable: scroll,
      builder: (context, _) {
        final offset = _offsetOf(scroll, layout);
        final floorTop = layout.screenY(layout.top + layout.pileExtent, offset);
        final spilled = {for (final book in widget.spilled) book.id: book};
        return Stack(
          children: [
            for (final book in widget.floor)
              if (widget.floorPositions[book.id] case final position?)
                _floorSpine(
                  book,
                  _floorPose(book, position, area, floorTop: floorTop),
                  baseLength,
                ),
            for (final MapEntry(key: id, value: pose) in _spilledPoses(
              area,
              floorTop: floorTop,
            ).entries)
              if (spilled[id] case final book?)
                _floorSpine(book, pose, baseLength, spilled: true),
          ],
        );
      },
    );
  }

  Widget _floorSpine(
    Book book,
    ScatterPose pose,
    double baseLength, {
    bool spilled = false,
  }) {
    final size = SpineMetrics.size(book, baseLength: baseLength);
    final reach = Offset(size.width, size.height).distance;
    final rearranging = widget.rearranging;
    return Positioned.fromRect(
      key: ValueKey('floor/${book.id}'),
      rect: Rect.fromCenter(center: pose.center, width: reach, height: reach),
      child: PileSpine(
        book: book,
        baseLength: baseLength,
        age: widget.ageOf(book),
        pose: SpineRestPose(rotation: pose.angle, offsetX: 0),
        liftable: !rearranging,
        onTap: rearranging && !spilled
            ? () => widget.onGather?.call(book.id)
            : null,
      ),
    );
  }

  Widget _pile(
    PileLayout layout,
    ScrollController scroll, {
    required PileSway? sway,
    required ValueNotifier<Book?>? focus,
  }) {
    final rows = _rows;
    final spacing = AppSpacing.of(context);
    final baseLength = _baseLength;
    final christmas = ChristmasDecor.on(context);
    final order = christmas
        ? (widget.key, Object.hashAll(widget.books.map((book) => book.id)))
        : null;
    final landing = _landing;
    final landingRow = landing == null ? -1 : _rowOf(landing);
    final indexByKey = {
      for (final (i, row) in rows.indexed) _keyOf(row).value: i,
    };
    return CustomScrollView(
      key: PileView.scrollKey,
      controller: scroll,
      physics: _physics,
      hitTestBehavior: HitTestBehavior.translucent,
      slivers: [
        SliverToBoxAdapter(
          child: ListenableBuilder(
            listenable: scroll,
            builder: (context, _) =>
                SizedBox(height: layout.topSpace(_offsetOf(scroll, layout))),
          ),
        ),
        if (widget.rearranging)
          SliverReorderableList(
            itemCount: rows.length,
            onReorderItem: _reordered,
            proxyDecorator: _lifted,
            itemBuilder: (context, index) => switch (rows[index]) {
              (:final book, gap: null) => _MovableSpine(
                key: _keyOf(rows[index]),
                index: index,
                extent: layout.extents[index],
                book: book,
                baseLength: baseLength,
                age: widget.ageOf(book),
                wiggle: AppMotion.reduceMotion(context) ? null : _wiggle,
                onMove: (to) =>
                    widget.onMoved?.call(book.id, _stackIndex(index) + to),
                isTop: index == 0,
                isBottom: index == rows.length - 1,
              ),
              _ => SizedBox(
                key: _keyOf(rows[index]),
                height: layout.extents[index],
              ),
            },
          )
        else
          SliverVariedExtentList.builder(
            itemCount: rows.length,
            itemExtentBuilder: (index, _) =>
                index < rows.length ? layout.extents[index] : null,
            findChildIndexCallback: (key) =>
                key is ValueKey<String> ? indexByKey[key.value] : null,
            itemBuilder: (context, index) => switch (rows[index]) {
              (:final book, gap: null) => SplashRise(
                key: _keyOf(rows[index]),
                row: index,
                child: _Landed(
                  landing: landing,
                  below: landing == null ? -1 : index - landingRow,
                  restRotation: SpineRestPose.of(book.id).rotation,
                  child: PileSpine(
                    book: book,
                    baseLength: baseLength,
                    age: widget.ageOf(book),
                    sway: sway,
                    row: index,
                    turn: _turn,
                    count: rows.length,
                    focus: focus,
                    detailed: _scale >= AppMotion.pileZoomDetailFrom,
                    decor: christmas
                        ? ChristmasTreeRow(
                            bookId: book.id,
                            row: index,
                            top: index == 0 ? order : null,
                          )
                        : null,
                  ),
                ),
              ),
              _ => SizedBox.shrink(key: _keyOf(rows[index])),
            },
          ),
        SliverToBoxAdapter(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: SizedBox(
                  key: PileView.floorKey,
                  width: baseLength + spacing.xxxl,
                  height: AppSizes.hairline,
                  child: ColoredBox(color: AppColors.of(context).borderSubtle),
                ),
              ),
              if (christmas &&
                  widget.floor.isEmpty &&
                  widget.spilled.isEmpty &&
                  rows.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: ChristmasGifts.height,
                  child: ChristmasGifts(clear: _clearOf(rows.last.book)),
                ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: ListenableBuilder(
            listenable: scroll,
            builder: (context, _) =>
                SizedBox(height: layout.bottomSpace(_offsetOf(scroll, layout))),
          ),
        ),
      ],
    );
  }

  double _clearOf(Book book) {
    final size = SpineMetrics.size(book, baseLength: _baseLength);
    final rest = SpineRestPose.of(book.id);
    return size.width / 2 +
        rest.offsetX.abs() +
        size.height * math.sin(rest.rotation.abs()) / 2;
  }

  int _stackIndex(int row) =>
      _rows.take(row).where((entry) => entry.gap == null).length;

  Widget _lifted(Widget child, int index, Animation<double> animation) =>
      AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.scale(
          scale: 1 + (AppMotion.liftScale - 1) * animation.value,
          child: child,
        ),
        child: child,
      );
}

class _MovableSpine extends StatelessWidget {
  const new({
    required this.index,
    required this.extent,
    required this.book,
    required this.baseLength,
    required this.age,
    required this.wiggle,
    required this.onMove,
    required this.isTop,
    required this.isBottom,
    super.key,
  });

  static const _phaseSalt = 0x3a11;

  final int index;
  final double extent;
  final Book book;
  final double baseLength;
  final double age;
  final Animation<double>? wiggle;
  final ValueChanged<int> onMove;
  final bool isTop;
  final bool isBottom;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rest = SpineRestPose.of(book.id);
    final phase = StableSeed.unit(book.id, salt: _phaseSalt);
    final spine = FlightHidden(
      bookId: book.id,
      child: BookSpine(book: book, baseLength: baseLength, age: age),
    );
    final wiggle = this.wiggle;
    return SizedBox(
      height: extent,
      child: Semantics(
        customSemanticsActions: {
          if (!isTop)
            CustomSemanticsAction(label: l10n.pileMoveUp): () => onMove(-1),
          if (!isBottom)
            CustomSemanticsAction(label: l10n.pileMoveDown): () => onMove(1),
        },
        child: ReorderableDragStartListener(
          index: index,
          child: OverflowBox(
            maxHeight: double.infinity,
            child: Center(
              child: Transform.translate(
                offset: Offset(rest.offsetX, 0),
                child: wiggle == null
                    ? Transform.rotate(angle: rest.rotation, child: spine)
                    : AnimatedBuilder(
                        animation: wiggle,
                        builder: (context, child) => Transform.rotate(
                          angle:
                              rest.rotation +
                              AppMotion.rearrangeJiggleDegrees *
                                  math.pi /
                                  180 *
                                  math.sin(
                                    2 * math.pi * (wiggle.value + phase),
                                  ),
                          child: child,
                        ),
                        child: spine,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Landed extends StatelessWidget {
  const new({
    required this.landing,
    required this.below,
    required this.restRotation,
    required this.child,
  });

  static const _resting = AlwaysStoppedAnimation<double>(0);

  final Landing? landing;
  final int below;
  final double restRotation;
  final Widget child;

  LandingPose get _pose =>
      landing?.poseFor(below, restRotation: restRotation) ?? still;

  @override
  Widget build(BuildContext context) {
    final landing = this.landing;
    return ListenableBuilder(
      listenable: landing?.motion ?? _resting,
      builder: (context, child) {
        final pose = _pose;
        return IgnorePointer(
          ignoring: below == 0 && landing != null && !landing.landed,
          child: Opacity(
            opacity: pose.opacity,
            child: Transform.translate(
              offset: Offset(0, pose.dy),
              child: Transform.rotate(
                angle: pose.angle,
                child: SpineGhostScope(
                  ghost: below == 0 ? landing?.ghost : null,
                  child: child!,
                ),
              ),
            ),
          ),
        );
      },
      child: OverflowBox(maxHeight: double.infinity, child: child),
    );
  }
}
