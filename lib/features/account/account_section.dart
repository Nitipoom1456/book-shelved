import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/account/account_cubit.dart';
import 'package:book_shelved/features/account/provider_name.dart';
import 'package:book_shelved/features/account/sync_tile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AccountSection extends StatelessWidget {
  const new({super.key});

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<AccountCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const DeleteAccountDialog(),
    );
    if (confirmed ?? false) await cubit.deleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AccountCubit>().state;
    final user = state.user;
    if (user == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final danger = AppColors.of(context).stateDanger;
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            ListTile(
              title: Text(l10n.accountSignedInWith(user.provider.label)),
            ),
            const SyncTile(),
            ListTile(
              enabled: !state.busy,
              title: Text(l10n.accountSignOut),
              subtitle: Text(l10n.accountSignOutHint),
              onTap: context.read<AccountCubit>().signOut,
            ),
            ListTile(
              enabled: !state.busy,
              textColor: danger,
              title: Text(l10n.accountDelete),
              subtitle: Text(l10n.accountDeleteHint),
              trailing: state.task == AccountTask.delete
                  ? SizedBox.square(
                      dimension: AppSizes.inlineSpinner,
                      child: CircularProgressIndicator(
                        strokeWidth: AppSizes.inlineSpinnerStroke,
                        semanticsLabel: l10n.accountDeleting,
                      ),
                    )
                  : null,
              onTap: () => _delete(context),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountMessages extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AccountCubit, AccountState>(
      listenWhen: (before, state) =>
          state.outcome != null && before.outcome != state.outcome,
      listener: (context, state) {
        final l10n = context.l10n;
        final message = switch (state.outcome) {
          AccountOutcome.deleted => l10n.accountDeleted,
          AccountOutcome.deleteUnsure => l10n.accountDeleteUnsure,
          AccountOutcome.sessionEnded => l10n.accountSessionEnded,
          AccountOutcome.offline => l10n.accountOffline,
          _ => null,
        };
        if (message == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      child: child,
    );
  }
}

class DeleteAccountDialog extends StatelessWidget {
  const new({super.key});

  static const confirmKey = Key('delete-account-confirm');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    return AlertDialog(
      title: Text(l10n.deleteAccountTitle),
      content: Text(l10n.deleteAccountBody),
      actionsPadding: EdgeInsets.all(spacing.lg),
      actions: [
        Row(
          spacing: spacing.md,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.deleteAccountKeep),
              ),
            ),
            Expanded(
              child: FilledButton(
                key: confirmKey,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.stateDanger,
                  foregroundColor: colors.bgCanvas,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.deleteAccountConfirm),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
