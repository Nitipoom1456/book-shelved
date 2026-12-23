import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/themes/theme_backdrop.dart';
import 'package:book_shelved/core/design_system/themes/theme_tile.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/core/themes/theme_names.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ThemePicker extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final state = context.watch<ThemeCubit>().state;
    final spacing = AppSpacing.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: spacing.md,
        children: [
          for (final theme in [...AppTheme.all, ?state.custom])
            _ThemeChoice(
              theme: theme,
              selected: theme == state.active,
              locked: state.locked.contains(theme),
            ),
          ThemeTile(
            label: state.custom == null ? l10n.themeMake : l10n.themeEdit,
            onTap: () => context.push('/theme'),
            child: ColoredBox(
              color: colors.bgSurface,
              child: Icon(
                state.custom == null ? Icons.add_rounded : Icons.tune_rounded,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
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
    final name = l10n.themeName(theme);
    return ThemeTile(
      label: name,
      selected: selected,
      note: switch (locked) {
        false => null,
        true when theme.season == null => l10n.themeNeedsLifetime,
        true => l10n.themeFreeInDecember,
      },
      onTap: () => _choose(context, name),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Theme(
            data: theme.data(MediaQuery.platformBrightnessOf(context)),
            child: ThemeBackdrop(still: !selected),
          ),
          if (locked)
            Center(
              child: GlassSurface(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.of(context).sm),
                  child: Icon(
                    Icons.lock_rounded,
                    color: AppColors.of(context).textPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _choose(BuildContext context, String name) async {
    final chosen = await context.read<ThemeCubit>().choose(theme);
    if (chosen || !context.mounted) return;
    if (theme.season == null) {
      await context.push('/paywall');
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.themeLocked(name))));
  }
}
