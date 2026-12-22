import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_labels.dart';
import 'package:material_ui/material_ui.dart';

Future<SwipeDirection?> showExploreDetails(
  BuildContext context, {
  required ExploreCard card,
  required Future<CatalogBook> details,
}) => showModalBottomSheet<SwipeDirection>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => ExploreDetailsSheet(card: card, details: details),
);

class ExploreDetailsSheet extends StatelessWidget {
  const new({required this.card, required this.details, super.key});

  static Key keyOf(SwipeDirection direction) =>
      Key('explore-details-${direction.name}');

  final ExploreCard card;
  final Future<CatalogBook> details;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final navigator = Navigator.of(context);
    final l10n = context.l10n;
    Widget choice(SwipeDirection direction) {
      void choose() => navigator.pop(direction);
      final label = Text(
        direction.label(l10n),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
      return Expanded(
        child: direction == SwipeDirection.want
            ? FilledButton(
                key: keyOf(direction),
                onPressed: choose,
                child: label,
              )
            : OutlinedButton(
                key: keyOf(direction),
                onPressed: choose,
                child: label,
              ),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            MediaQuery.sizeOf(context).height * AppSizes.sheetHeightFactor,
      ),
      child: GlassSurface(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.of(context).xl),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(spacing.screenMargin),
                  child: FutureBuilder(
                    future: details,
                    initialData: card.book,
                    builder: (context, snapshot) =>
                        _About(card: card, book: snapshot.data ?? card.book),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  spacing.screenMargin,
                  0,
                  spacing.screenMargin,
                  spacing.lg,
                ),
                child: Row(
                  spacing: spacing.sm,
                  children: [
                    choice(SwipeDirection.skip),
                    choice(SwipeDirection.have),
                    choice(SwipeDirection.want),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _About extends StatelessWidget {
  const new({required this.card, required this.book});

  final ExploreCard card;
  final CatalogBook book;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final secondary = typography.bodySecondary.copyWith(
      color: colors.textSecondary,
    );
    final byline = [
      ...book.authors,
      if (book.publishedYear case final year?) '$year',
    ].join(' · ');
    final pages = book.pageCount ?? card.book.pageCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.lg,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: spacing.lg,
          children: [
            BookCover(book: card.preview, width: AppSizes.exploreDetailCover),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: spacing.xs,
                children: [
                  Semantics(
                    header: true,
                    namesRoute: true,
                    child: Text(
                      card.book.title,
                      style: typography.bookTitle.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (byline.isNotEmpty) Text(byline, style: secondary),
                  if (pages != null)
                    Text(l10n.addBookPages(pages), style: secondary),
                  Text(
                    card.reason.label(l10n),
                    style: typography.labelMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (book.description case final description?)
          Text(
            description,
            style: typography.body.copyWith(color: colors.textPrimary),
          ),
      ],
    );
  }
}
