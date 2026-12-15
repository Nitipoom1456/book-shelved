import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/settings/settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SettingsCubit(context.read()),
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final cubit = context.read<SettingsCubit>();
    final soundOn = context.select<SettingsCubit, bool>((c) => c.state.soundOn);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: EdgeInsets.all(spacing.screenMargin),
        children: [
          Text(
            l10n.settingsSound.toUpperCase(),
            style: AppTypography.of(context)
                .labelCapsFor(Localizations.localeOf(context))
                .copyWith(color: colors.textSecondary),
          ),
          SizedBox(height: spacing.sm),
          GlassSurface(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    value: soundOn,
                    onChanged: (on) => cubit.setSoundOn(on: on),
                    title: Text(l10n.settingsGongSound),
                    subtitle: Text(l10n.settingsGongSoundHint),
                  ),
                  Semantics(
                    container: true,
                    child: ListTile(
                      leading: const Icon(Icons.play_arrow_rounded),
                      title: Text(l10n.settingsHearGong),
                      onTap: cubit.hearGong,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
