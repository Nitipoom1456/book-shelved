import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:material_ui/material_ui.dart';

class PileView extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final baseLength = SpineMetrics.baseLengthFor(
      MediaQuery.sizeOf(context).width,
    );
    final top = spacing.xl;
    final pileExtent = extentOf(books);
    final indexById = {for (final (i, book) in books.indexed) book.id: i};
    return CustomScrollView(
      key: scrollKey,
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) => SliverToBoxAdapter(
            child: SizedBox(
              height: math.max(
                top,
                constraints.viewportMainAxisExtent -
                    pileExtent -
                    AppSizes.hairline -
                    bottomInset,
              ),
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
            age: ageOf(books[index]),
          ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: SizedBox(
              key: floorKey,
              width: baseLength + spacing.xxxl,
              height: AppSizes.hairline,
              child: ColoredBox(color: AppColors.of(context).borderSubtle),
            ),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: bottomInset)),
      ],
    );
  }
}
