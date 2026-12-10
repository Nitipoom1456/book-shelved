import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

class PileView extends StatefulWidget {
  const new({
    required this.books,
    required this.bottomInset,
    super.key,
    this.ageOf = _clean,
  });

  static double _clean(Book book) => 0;

  static const scrollKey = Key('pile-scroll');
  static const floorKey = Key('pile-floor');

  final List<Book> books;
  final double bottomInset;
  final double Function(Book book) ageOf;

  static double extentOf(List<Book> books) => books.fold(
    0,
    (total, book) => total + SpineMetrics.thickness(book.pageCount),
  );

  static int rowAt(List<Book> books, double offset) {
    var bottom = 0.0;
    for (final (row, book) in books.indexed) {
      bottom += SpineMetrics.thickness(book.pageCount);
      if (offset < bottom) return row;
    }
    return math.max(0, books.length - 1);
  }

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
  final _scroll = ScrollController();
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

  double _floorGap(double viewport) => math.max(
    AppSpacing.of(context).xl,
    viewport -
        _rows.fold(0.0, (total, row) => total + _extentOf(row)) -
        AppSizes.hairline -
        widget.bottomInset,
  );

  void _grab(DragStartDetails details) {
    final viewport = context.size!.height;
    final offset =
        details.localPosition.dy + _scroll.offset - _floorGap(viewport);
    _sway.grab(row: PileView.rowAt(widget.books, offset));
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
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final spacing = AppSpacing.of(context);
    final baseLength = SpineMetrics.baseLengthFor(
      MediaQuery.sizeOf(context).width,
    );
    final sway = AppMotion.reduceMotion(context) ? null : _sway;
    final indexByKey = {
      for (final (i, row) in rows.indexed) _keyOf(row).value: i,
    };
    final pile = CustomScrollView(
      key: PileView.scrollKey,
      controller: _scroll,
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) => SliverToBoxAdapter(
            child: SizedBox(
              height: _floorGap(constraints.viewportMainAxisExtent),
            ),
          ),
        ),
        SliverVariedExtentList.builder(
          itemCount: rows.length,
          itemExtentBuilder: (index, _) =>
              index < rows.length ? _extentOf(rows[index]) : null,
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
        SliverToBoxAdapter(child: SizedBox(height: widget.bottomInset)),
      ],
    );
    if (sway == null) return pile;
    return GestureDetector(
      onHorizontalDragStart: _grab,
      onHorizontalDragUpdate: _drag,
      onHorizontalDragEnd: _release,
      onHorizontalDragCancel: _cancel,
      child: pile,
    );
  }
}
