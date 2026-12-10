import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class Desk extends StatelessWidget {
  const new({super.key});

  static const emptySlotKey = Key('desk-empty-slot');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final books = context
        .select<PileCubit, List<Book>>((cubit) => cubit.state.desk)
        .take(deskCapacity)
        .toList();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.of(context).lg),
        boxShadow: AppElevation.of(context).mid,
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing.md,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.pileDeskTitle.toUpperCase(),
                      style: typography
                          .labelCapsFor(Localizations.localeOf(context))
                          .copyWith(color: colors.textSecondary),
                    ),
                  ),
                ),
                if (books.isNotEmpty)
                  Text(
                    l10n.pileDeskCount(books.length, deskCapacity),
                    style: typography.labelMedium.copyWith(
                      color: colors.textTertiary,
                    ),
                  ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: spacing.md,
              children: [
                for (var slot = 0; slot < deskCapacity; slot++)
                  Expanded(
                    child: slot < books.length
                        ? _DeskBook(book: books[slot])
                        : const _EmptySlot(key: emptySlotKey),
                  ),
              ],
            ),
            if (books.isEmpty)
              Text(
                l10n.pileDeskEmpty,
                textAlign: TextAlign.center,
                style: typography.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DeskBook extends StatelessWidget {
  const new({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: BookSpine.semanticLabel(book),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.push('/book/${book.id}', extra: book),
          child: Column(
            spacing: AppSpacing.of(context).xs,
            children: [
              CoverThumbnail(
                seed: book.id,
                width: AppSizes.deskCover,
                coverUrl: book.coverUrl,
                coverPath: book.coverPath,
              ),
              ExcludeSemantics(
                child: Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.of(context).labelMedium
                      .copyWith(color: AppColors.of(context).textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        painter: _DashedOutline(
          color: AppColors.of(context).borderSubtle,
          radius: AppRadii.of(context).sm,
        ),
        child: const SizedBox(
          width: AppSizes.deskCover,
          height: AppSizes.deskCover / CoverThumbnail.aspectRatio,
        ),
      ),
    );
  }
}

class _DashedOutline extends CustomPainter {
  const new({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = AppSizes.hairline / 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(inset),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hairline;
    for (final metric in outline.computeMetrics()) {
      for (
        var start = 0.0;
        start < metric.length;
        start += AppSizes.dashLength + AppSizes.dashGap
      ) {
        canvas.drawPath(
          metric.extractPath(start, start + AppSizes.dashLength),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}
