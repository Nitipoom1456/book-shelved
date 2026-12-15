import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/core/themes/theme_names.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SeasonThemeCard extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ThemeCubit?>();
    final theme = cubit?.state.announce;
    return AnimatedSize(
      duration: AppMotion.standard,
      curve: AppMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: cubit == null || theme == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.of(context).md),
              child: _Card(cubit: cubit, theme: theme),
            ),
    );
  }
}

class _Card extends StatelessWidget {
  const new({required this.cubit, required this.theme});

  final ThemeCubit cubit;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    return Semantics(
      container: true,
      child: GlassSurface(
        tint: colors.accentPrimary,
        child: Padding(
          padding: EdgeInsets.only(left: spacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: spacing.xs,
                    children: [
                      Text(
                        l10n.themeAnnounceTitle(l10n.themeName(theme)),
                        style: typography.labelMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.themeAnnounceBody,
                        style: typography.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: cubit.useAnnounced,
                child: Text(l10n.themeAnnounceUse),
              ),
              IconButton(
                onPressed: cubit.dismissAnnouncement,
                tooltip: l10n.themeAnnounceDismiss,
                icon: Icon(Icons.close_rounded, color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
