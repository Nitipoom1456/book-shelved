import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:book_shelved/features/spine_finish/spine_finish_row.dart';
import 'package:book_shelved/features/spine_photo/widgets/size_chips.dart';
import 'package:book_shelved/features/spine_photo/widgets/spine_actions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SizeCard extends StatelessWidget {
  const new({required this.book, super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final cubit = context.read<BookDetailCubit>();
    final size = book.size;
    return GlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.of(context).lg),
      child: Padding(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing.md,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.sizeAndSpine.toUpperCase(),
                style: typography
                    .labelCapsFor(Localizations.localeOf(context))
                    .copyWith(color: colors.textSecondary),
              ),
            ),
            Row(
              spacing: spacing.lg,
              children: [
                SizedBox(
                  height: AppSizes.spineDetailHeight,
                  child: ExcludeSemantics(
                    child: FittedBox(
                      child: RotatedBox(
                        quarterTurns: 1,
                        child: HeroMode(
                          enabled: false,
                          child: BookSpine(book: book),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: spacing.xs,
                    children: [
                      Text(
                        sizeSummary(context, size),
                        style: typography.body.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        switch (size.source) {
                          SizeSource.api => l10n.sizeFromGoogle,
                          SizeSource.chip => l10n.sizeFromYou,
                          SizeSource.estimate => l10n.sizeEstimated,
                        },
                        style: typography.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      SpineActions(
                        photo: book.spinePhoto,
                        onChanged: (photo) =>
                            cubit.changeSpinePhoto(photo).ignore(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizeChips(
              size: size,
              onChanged: (sizeClass) => cubit.changeSize(sizeClass).ignore(),
            ),
            if (SpineFinishRow.offeredFor(book))
              SpineFinishRow(book: book, age: cubit.state.spineAge),
          ],
        ),
      ),
    );
  }
}
