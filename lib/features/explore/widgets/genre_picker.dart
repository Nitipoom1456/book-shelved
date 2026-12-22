import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_cubit.dart';
import 'package:book_shelved/features/explore/explore_labels.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class GenrePicker extends StatelessWidget {
  const new({super.key});

  static const startKey = Key('explore-genres-start');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final cubit = context.read<ExploreCubit>();
    final state = context.watch<ExploreCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.exploreGenresTitle,
                    style: typography.displayTitle.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                SizedBox(height: spacing.sm),
                Text(
                  l10n.exploreGenresBody(ExploreState.genresNeeded),
                  style: typography.body.copyWith(color: colors.textSecondary),
                ),
                SizedBox(height: spacing.xxl),
                Wrap(
                  spacing: spacing.sm,
                  runSpacing: spacing.sm,
                  children: [
                    for (final genre in ExploreGenre.values)
                      _GenreChip(
                        label: genre.label(l10n),
                        selected: state.picked.contains(genre),
                        onTap:
                            state.genresPicked && !state.picked.contains(genre)
                            ? null
                            : () => cubit.toggleGenre(genre),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: spacing.lg),
        FilledButton(
          key: startKey,
          onPressed: state.genresPicked
              ? () => cubit.confirmGenres().ignore()
              : null,
          child: Text(
            l10n.exploreGenresStart(
              state.picked.length,
              ExploreState.genresNeeded,
            ),
          ),
        ),
      ],
    );
  }
}

class _GenreChip extends StatelessWidget {
  const new({required this.label, required this.selected, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final ink = switch ((selected, onTap)) {
      (true, _) => colors.bgSurface,
      (false, null) => colors.textTertiary,
      (false, _) => colors.textPrimary,
    };
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.textPrimary : colors.bgSurface,
        shape: StadiumBorder(side: BorderSide(color: colors.borderSubtle)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.glassIconButton,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.lg,
                vertical: spacing.sm,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: AppTypography.of(context).labelMedium
                      .copyWith(color: ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
