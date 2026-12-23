import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/platform/platform_pickers.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/entitlement/dev_entitlement_switch.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/features/account/account_cubit.dart';
import 'package:book_shelved/features/account/account_section.dart';
import 'package:book_shelved/features/account/aside_cubit.dart';
import 'package:book_shelved/features/account/aside_tile.dart';
import 'package:book_shelved/features/account/sync_cubit.dart';
import 'package:book_shelved/features/buy_online/store_region_label.dart';
import 'package:book_shelved/features/settings/settings_cubit.dart';
import 'package:book_shelved/features/settings/widgets/theme_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => SettingsCubit(
            context.read(),
            context.read(),
            context.read(),
            context.read(),
            context.read(),
          ),
        ),
        BlocProvider(create: (context) => AccountCubit(context.read())),
        BlocProvider(create: (context) => SyncCubit(context.read())),
        BlocProvider(create: (context) => AsideCubit(context.read())),
      ],
      child: const AccountMessages(child: _SettingsView()),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final signedIn = context.select<AccountCubit, bool>(
      (c) => c.state.user != null,
    );
    final spacing = AppSpacing.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: EdgeInsets.all(spacing.screenMargin),
        children: [
          const _Lifetime(),
          _Heading(l10n.notificationsTitle),
          SizedBox(height: spacing.sm),
          const _Notifications(),
          SizedBox(height: spacing.xl),
          _Heading(l10n.settingsSound),
          SizedBox(height: spacing.sm),
          const _Sound(),
          SizedBox(height: spacing.xl),
          _Heading(l10n.settingsMotion),
          SizedBox(height: spacing.sm),
          const _Motion(),
          SizedBox(height: spacing.xl),
          _Heading(l10n.buyOnlineTitle),
          SizedBox(height: spacing.sm),
          const _StoreRegion(),
          SizedBox(height: spacing.xl),
          _Heading(l10n.wrappedArchiveTitle),
          SizedBox(height: spacing.sm),
          const _WrappedYears(),
          SizedBox(height: spacing.xl),
          _Heading(l10n.settingsTheme),
          SizedBox(height: spacing.sm),
          const ThemePicker(),
          if (signedIn) ...[
            SizedBox(height: spacing.xl),
            _Heading(l10n.accountTitle),
            SizedBox(height: spacing.sm),
            const AccountSection(),
          ],
          const AsideTile(),
          if (kDebugMode) ...[
            SizedBox(height: spacing.xl),
            const GlassSurface(
              child: Material(
                type: MaterialType.transparency,
                child: DevEntitlementSwitch(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Lifetime extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final service = context.read<EntitlementService>();
    if (!context.read<LifetimeShop>().isOpen) return const SizedBox.shrink();
    return StreamBuilder<Entitlement>(
      stream: service.watch(),
      initialData: service.current,
      builder: (context, snapshot) => snapshot.data == Entitlement.lifetime
          ? const SizedBox.shrink()
          : Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.of(context).xl),
              child: GlassSurface(
                child: Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    title: Text(l10n.paywallTitle),
                    subtitle: Text(l10n.paywallBody),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: AppColors.of(context).textTertiary,
                    ),
                    onTap: () => context.push('/paywall'),
                  ),
                ),
              ),
            ),
    );
  }
}

class _Notifications extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final cubit = context.read<SettingsCubit>();
    final settings = context.select<SettingsCubit, NotificationSettings>(
      (c) => c.state.notifications,
    );
    final rows = [
      (
        ReminderKind.anniversary,
        l10n.notificationsAnniversaries,
        l10n.notificationsAnniversariesHint,
      ),
      (
        ReminderKind.monthly,
        l10n.notificationsMonthly,
        l10n.notificationsMonthlyHint,
      ),
      (
        ReminderKind.wrapped,
        l10n.notificationsWrapped,
        l10n.notificationsWrappedHint,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.sm,
      children: [
        if (!settings.allowed)
          Semantics(
            container: true,
            child: _AccessCard(access: settings.access),
          ),
        GlassSurface(
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final (kind, title, hint) in rows)
                  SwitchListTile.adaptive(
                    value: settings.allowed && settings.enabled.contains(kind),
                    onChanged: settings.allowed
                        ? (on) => cubit.setReminder(kind, on: on)
                        : null,
                    title: Text(title),
                    subtitle: Text(hint),
                  ),
              ],
            ),
          ),
        ),
        Text(
          l10n.notificationsQuiet,
          style: AppTypography.of(context).bodySecondary
              .copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _AccessCard extends StatelessWidget {
  const new({required this.access});

  final NotificationAccess access;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final cubit = context.read<SettingsCubit>();
    final blocked = access == NotificationAccess.denied;
    return GlassSurface(
      tint: colors.accentPrimary,
      child: Padding(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing.sm,
          children: [
            Text(
              blocked
                  ? l10n.notificationsBlockedTitle
                  : l10n.notificationsOffTitle,
              style: typography.labelMedium.copyWith(color: colors.textPrimary),
            ),
            Text(
              blocked
                  ? l10n.notificationsBlockedBody
                  : l10n.notificationsOffBody,
              style: typography.bodySecondary.copyWith(
                color: colors.textSecondary,
              ),
            ),
            FilledButton(
              onPressed: blocked
                  ? cubit.openPhoneSettings
                  : cubit.turnOnNotifications,
              child: Text(
                blocked
                    ? l10n.notificationsOpenPhoneSettings
                    : l10n.notificationsTurnOn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sound extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SettingsCubit>();
    final soundOn = context.select<SettingsCubit, bool>((c) => c.state.soundOn);
    return GlassSurface(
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
    );
  }
}

class _Motion extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SettingsCubit>();
    final tiltOn = context.select<SettingsCubit, bool>((c) => c.state.tiltOn);
    final smashOn = context.select<SettingsCubit, bool>(
      (c) => c.state.shakeSmashOn,
    );
    final reduced = AppMotion.reduceMotion(context);
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            SwitchListTile.adaptive(
              value: tiltOn && !reduced,
              onChanged: reduced ? null : (on) => cubit.setTiltOn(on: on),
              title: Text(l10n.settingsTiltTurn),
              subtitle: Text(
                reduced
                    ? l10n.settingsTiltTurnReduced
                    : l10n.settingsTiltTurnHint,
              ),
            ),
            SwitchListTile.adaptive(
              value: smashOn && !reduced,
              onChanged: reduced ? null : (on) => cubit.setShakeSmashOn(on: on),
              title: Text(l10n.settingsShakeSmash),
              subtitle: Text(
                reduced
                    ? l10n.settingsTiltTurnReduced
                    : l10n.settingsShakeSmashHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreRegion extends StatelessWidget {
  const new();

  Future<void> _choose(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<SettingsCubit>();
    final region = await showAppActionSheet(
      context,
      title: l10n.settingsStoreRegion,
      actions: [
        for (final region in StoreRegion.values)
          AppSheetAction(label: region.label(l10n), value: region),
      ],
    );
    if (region != null) await cubit.setStoreRegion(region);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final region = context.select<SettingsCubit, StoreRegion>(
      (c) => c.state.storeRegion,
    );
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          title: Text(l10n.settingsStoreRegion),
          subtitle: Text(l10n.settingsStoreRegionHint),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(region.label(l10n)),
              Icon(
                Icons.chevron_right,
                color: AppColors.of(context).textTertiary,
              ),
            ],
          ),
          onTap: () => _choose(context),
        ),
      ),
    );
  }
}

class _WrappedYears extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          title: Text(l10n.settingsWrapped),
          subtitle: Text(l10n.settingsWrappedHint),
          trailing: Icon(
            Icons.chevron_right,
            color: AppColors.of(context).textTertiary,
          ),
          onTap: () => context.push('/wrapped'),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: AppTypography.of(context)
            .labelCapsFor(Localizations.localeOf(context))
            .copyWith(color: AppColors.of(context).textSecondary),
      ),
    );
  }
}
