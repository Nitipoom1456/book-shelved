import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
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

class _PileViewState extends State<PileView>
    with SingleTickerProviderStateMixin {
  late final _sway = PileSway(vsync: this);
  final _scroll = ScrollController();

  double _floorGap(double viewport) => math.max(
    AppSpacing.of(context).xl,
    viewport -
        PileView.extentOf(widget.books) -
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
    _sway.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final books = widget.books;
    final spacing = AppSpacing.of(context);
    final baseLength = SpineMetrics.baseLengthFor(
      MediaQuery.sizeOf(context).width,
    );
    final sway = AppMotion.reduceMotion(context) ? null : _sway;
    final indexById = {for (final (i, book) in books.indexed) book.id: i};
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
          itemCount: books.length,
          itemExtentBuilder: (index, _) => index < books.length
              ? SpineMetrics.thickness(books[index].pageCount)
              : null,
          findChildIndexCallback: (key) =>
              key is ValueKey<String> ? indexById[key.value] : null,
          itemBuilder: (context, index) => PileSpine(
            key: ValueKey(books[index].id),
            book: books[index],
            baseLength: baseLength,
            age: widget.ageOf(books[index]),
            sway: sway,
            row: index,
            count: books.length,
          ),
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
