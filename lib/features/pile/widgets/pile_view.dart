import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/pile_layout.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:book_shelved/features/pile/widgets/focus_label.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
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
  });

  static double _clean(Book book) => 0;

  static int _fresh(Book book) => 0;

  static const scrollKey = Key('pile-scroll');
  static const floorKey = Key('pile-floor');

  final List<Book> books;
  final double bottomInset;
  final double Function(Book book) ageOf;
  final int Function(Book book) daysOf;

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
  final _gaps = <String, _Gap>{};
  late List<_Row> _rows = _rowsOf(widget.books);

  @override
  void didUpdateWidget(PileView oldWidget) {
    super.didUpdateWidget(oldWidget);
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

  static double _extentOf(_Row row) {
    final thickness = SpineMetrics.thickness(row.book.pageCount);
    return switch (row.gap) {
      null => thickness,
      final gap => thickness * (1 - gap.controller.value).clamp(0.0, 1.0),
    };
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
      focusable: (row) => rows[row].gap == null,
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
            (:final book, gap: null) => PileSpine(
              key: _keyOf(rows[index]),
              book: book,
              baseLength: baseLength,
              age: widget.ageOf(book),
              sway: sway,
              row: index,
              count: rows.length,
              focus: focus,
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
