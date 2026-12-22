import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class NotificationSheet extends StatelessWidget {
  const new({super.key});

  static Future<bool?> show(BuildContext context) => showModalBottomSheet<bool>(
    context: context,
    isDismissible: false,
    isScrollControlled: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.transparent,
    builder: (context) => const NotificationSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final radius = AppRadii.of(context).xl;
    final notifications = context.read<Notifications>();
    final navigator = Navigator.of(context);
    Future<void> choose(Future<void> Function() choice) async {
      navigator.pop(true);
      await choice();
    }

    return GlassSurface(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.screenMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing.lg,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.notificationsAskTitle,
                  style: typography.displayTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Text(
                l10n.notificationsAskBody,
                style: typography.body.copyWith(color: colors.textSecondary),
              ),
              GlassSurface(
                child: Padding(
                  padding: EdgeInsets.all(spacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: spacing.sm,
                    children: [
                      _Promise(
                        icon: Icons.looks_one_outlined,
                        text: l10n.notificationsAskCap,
                      ),
                      _Promise(
                        icon: Icons.bedtime_outlined,
                        text: l10n.notificationsAskQuiet,
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                spacing: spacing.sm,
                children: [
                  OutlinedButton(
                    onPressed: () => choose(notifications.notNow),
                    child: Text(l10n.notificationsNotNow),
                  ),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => choose(notifications.allow),
                      child: Text(
                        l10n.notificationsTurnOn,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Promise extends StatelessWidget {
  const new({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      spacing: AppSpacing.of(context).sm,
      children: [
        Icon(icon, color: colors.accentPickle),
        Expanded(
          child: Text(
            text,
            style: AppTypography.of(context).body
                .copyWith(color: colors.textPrimary),
          ),
        ),
      ],
    );
  }
}
