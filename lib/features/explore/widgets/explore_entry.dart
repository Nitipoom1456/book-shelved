import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_visit.dart';
import 'package:material_ui/material_ui.dart';

class ExplorePill extends StatelessWidget {
  const new({required this.pileId, super.key});

  final String pileId;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final full = BorderRadius.circular(AppRadii.of(context).full);
    return Semantics(
      container: true,
      button: true,
      child: GlassSurface(
        borderRadius: full,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: full,
            onTap: () => openExplore(context, pileId).ignore(),
            child: SizedBox(
              height: AppSizes.glassIconButton,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: spacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: spacing.sm,
                  children: [
                    Icon(
                      Icons.explore_outlined,
                      size: AppSizes.inlineSpinner,
                      color: colors.textPrimary,
                    ),
                    Flexible(
                      child: Text(
                        context.l10n.exploreOpen,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.of(context).labelMedium
                            .copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ExploreStartButton extends StatelessWidget {
  const new({required this.pileId, super.key});

  final String pileId;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: () => openExplore(context, pileId).ignore(),
    icon: const Icon(Icons.explore_outlined),
    label: Text(context.l10n.exploreStart),
  );
}
