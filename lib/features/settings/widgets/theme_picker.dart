import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/themes/theme_backdrop.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/core/themes/theme_names.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ThemePicker extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ThemeCubit>().state;
    final spacing = AppSpacing.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: spacing.md,
        children: [
          for (final theme in AppTheme.all)
            _ThemeTile(
              theme: theme,
              selected: theme == state.active,
              locked: state.locked.contains(theme),
            ),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const new({
    required this.theme,
    required this.selected,
    required this.locked,
  });

  final AppTheme theme;
  final bool selected;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final radius = BorderRadius.circular(AppRadii.of(context).md);
    final name = l10n.themeName(theme);
    return Semantics(
      button: true,
      selected: selected,
      label: locked ? '$name, ${l10n.themeFreeInDecember}' : name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => _choose(context, name),
        child: SizedBox(
          width: AppSizes.themePreviewWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: spacing.xs,
            children: [
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: selected
                        ? colors.accentPrimary
                        : colors.borderSubtle,
                    width: selected ? AppSizes.selectedRing : AppSizes.hairline,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: SizedBox(
                    height: AppSizes.themePreviewHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Theme(
                          data: theme.data(
                            MediaQuery.platformBrightnessOf(context),
                          ),
                          child: ThemeBackdrop(still: !selected),
                        ),
                        if (locked)
                          Center(
                            child: GlassSurface(
                              child: Padding(
                                padding: EdgeInsets.all(spacing.sm),
                                child: Icon(
                                  Icons.lock_rounded,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Text(
                name,
                style: typography.labelMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              if (locked)
                Text(
                  l10n.themeFreeInDecember,
                  style: typography.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _choose(BuildContext context, String name) async {
    final chosen = await context.read<ThemeCubit>().choose(theme);
    if (chosen || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.themeLocked(name))));
  }
}
