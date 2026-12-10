import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/landing.dart';
import 'package:book_shelved/features/pile/pile_layout.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:book_shelved/features/pile/widgets/focus_label.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class PileView extends StatefulWidget {
  const new({
    required this.books,
    required this.bottomInset,
    super.key,
    this.ageOf = _clean,
    this.daysOf = _fresh,
    this.landing,
    this.onLandingStarted,
    this.smashing = false,
    this.onSmash,
  });

  static double _clean(Book book) => 0;

  static int _fresh(Book book) => 0;

  static const scrollKey = Key('pile-scroll');
  static const floorKey = Key('pile-floor');

  final List<Book> books;
  final double bottomInset;
  final double Function(Book book) ageOf;
  final int Function(Book book) daysOf;
  final String? landing;
  final VoidCallback? onLandingStarted;
  final bool smashing;
  final ValueChanged<Map<String, ScatterPose>>? onSmash;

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

class _PileViewState extends State<PileView> with TickerProviderStateMixin {
  late final _sway = PileSway(vsync: this);
  final _focused = ValueNotifier<Book?>(null);
  ScrollController? _scroll;
  Duration? _lastTick;
  Landing? _landing;
  final _gaps = <String, _Gap>{};
  late List<_Row> _rows = _rowsOf(widget.books);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(_prepareLanding);
    });
    if (widget.smashing) _smashAfterFrame();
  }

  @override
  void didUpdateWidget(PileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.smashing && !oldWidget.smashing) _smashAfterFrame();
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
    final thickness = SpineMetrics.thickness(row.book.pageCount);
    if (row.gap case final gap?) {
      return thickness * (1 - gap.controller.value).clamp(0.0, 1.0);
    }
    if (_landing case final landing? when landing.bookId == row.book.id) {
      return math.max(precisionErrorTolerance, thickness * landing.open.value);
    }
    return thickness;
  }

  PileLayout _layoutFor(double viewport) => PileLayout(
    extents: [for (final row in _rows) _extentOf(row)],
    viewport: viewport,
    bottomInset: widget.bottomInset,
    restingGap: AppSpacing.of(context).xl,
  );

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
    _focused.value = book;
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
    widget.onLandingStarted?.call();
    await _bringIntoView(landing);
    if (!_current(landing)) return;
    final position = _scroll!.position;
    final layout = _layoutFor(position.viewportDimension);
    final row = _rowOf(landing);
    if (row < 0) return;
    final thickness = SpineMetrics.thickness(_rows[row].book.pageCount);
    landing
      ..top = layout.top
      ..extent = layout.extents[row]
      ..fallFrom =
          -(layout.rowTop(row) -
              position.pixels +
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
    final thickness = SpineMetrics.thickness(_rows[row].book.pageCount);
    final bottom = layout.rowTop(row) + layout.extents[row];
    final visibleBottom =
        position.pixels + position.viewportDimension - widget.bottomInset;
    if (bottom - thickness >= position.pixels && bottom <= visibleBottom) {
      return;
    }
    final target = (bottom - thickness / 2 - layout.line).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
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
    final width = context.size!.width;
    final reduceMotion = AppMotion.reduceMotion(context);
    final rows = _rows;
    final poses = <String, ScatterPose>{};
    for (final (row, entry) in rows.indexed) {
      final top = layout.rowTop(row) - position.pixels;
      final extent = layout.extents[row];
      final onScreen = top + extent > 0 && top < position.viewportDimension;
      if (entry.gap != null || !onScreen) continue;
      poses[entry.book.id] = _poseOn(
        entry.book,
        row: row,
        count: rows.length,
        center: Offset(width / 2, top + extent / 2),
        swaying: !reduceMotion,
      );
    }
    onSmash(poses);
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

  void _grab(DragStartDetails details) {
    final scroll = _scroll!;
    final layout = _layoutFor(scroll.position.viewportDimension);
    _sway.grab(row: layout.rowAt(details.localPosition.dy + scroll.offset));
  }

  void _drag(DragUpdateDetails details) => _sway.drag(details.primaryDelta!);

  void _release(DragEndDetails details) =>
      _sway.release(details.velocity.pixelsPerSecond.dx);

  void _cancel() => _sway.release(0);

  @override
  void dispose() {
    for (final gap in _gaps.values) {
      gap.controller.dispose();
    }
    _sway.dispose();
    _scroll?.dispose();
    _focused.dispose();
    _landing?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocus());
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _layoutFor(constraints.maxHeight);
        final scroll = _scroll ??= ScrollController(
          initialScrollOffset: layout.restingOffset,
        )..addListener(_refocus);
        final reduceMotion = AppMotion.reduceMotion(context);
        final sway = reduceMotion ? null : _sway;
        final pile = _pile(
          layout,
          scroll,
          sway: sway,
          focus: reduceMotion ? null : _focused,
        );
        return Stack(
          children: [
            if (sway == null)
              pile
            else
              GestureDetector(
                onHorizontalDragStart: _grab,
                onHorizontalDragUpdate: _drag,
                onHorizontalDragEnd: _release,
                onHorizontalDragCancel: _cancel,
                child: pile,
              ),
            Positioned.fill(
              child: FocusLabel(
                focus: _focused,
                daysOf: widget.daysOf,
                lifted: DeskDragScope.maybeOf(context)?.hidden,
              ),
            ),
          ],
        );
      },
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
    final baseLength = SpineMetrics.baseLengthFor(
      MediaQuery.sizeOf(context).width,
    );
    final landing = _landing;
    final landingRow = landing == null ? -1 : _rowOf(landing);
    final indexByKey = {
      for (final (i, row) in rows.indexed) _keyOf(row).value: i,
    };
    return CustomScrollView(
      key: PileView.scrollKey,
      controller: scroll,
      slivers: [
        SliverToBoxAdapter(child: SizedBox(height: layout.top)),
        SliverVariedExtentList.builder(
          itemCount: rows.length,
          itemExtentBuilder: (index, _) =>
              index < rows.length ? layout.extents[index] : null,
          findChildIndexCallback: (key) =>
              key is ValueKey<String> ? indexByKey[key.value] : null,
          itemBuilder: (context, index) => switch (rows[index]) {
            (:final book, gap: null) => _Landed(
              key: _keyOf(rows[index]),
              landing: landing,
              below: landing == null ? -1 : index - landingRow,
              restRotation: SpineRestPose.of(book.id).rotation,
              child: PileSpine(
                book: book,
                baseLength: baseLength,
                age: widget.ageOf(book),
                sway: sway,
                row: index,
                count: rows.length,
                focus: focus,
              ),
            ),
            _ => SizedBox.shrink(key: _keyOf(rows[index])),
          },
        ),
        SliverToBoxAdapter(
          child: Center(
            child: SizedBox(
              key: PileView.floorKey,
              width: baseLength + spacing.xxxl,
              height: AppSizes.hairline,
              child: ColoredBox(color: AppColors.of(context).borderSubtle),
            ),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: layout.bottom)),
      ],
    );
  }
}

class _Landed extends StatelessWidget {
  const new({
    required this.landing,
    required this.below,
    required this.restRotation,
    required this.child,
    super.key,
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
              child: Transform.rotate(angle: pose.angle, child: child),
            ),
          ),
        );
      },
      child: OverflowBox(maxHeight: double.infinity, child: child),
    );
  }
}
