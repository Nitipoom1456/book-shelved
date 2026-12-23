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
            ListTile(title: Text(user.describe(l10n))),
            for (final provider in state.linkable)
              ListTile(
                enabled: !state.busy,
                title: Text(l10n.accountLink(provider.label)),
                subtitle: Text(l10n.accountLinkHint),
                trailing: state.task == AccountTask.link
                    ? _Spinner(l10n.accountLinking(provider.label))
                    : null,
                onTap: () => context.read<AccountCubit>().link(provider),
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
                  ? _Spinner(l10n.accountDeleting)
                  : null,
              onTap: () => _delete(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const new(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizes.inlineSpinner,
    child: CircularProgressIndicator(
      strokeWidth: AppSizes.inlineSpinnerStroke,
      semanticsLabel: label,
    ),
  );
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
        final other = state.linkable.firstOrNull?.label ?? '';
        if (state.outcome == AccountOutcome.signInTaken) {
          showDialog<void>(
            context: context,
            builder: (context) => SignInTakenDialog(other),
          ).ignore();
          return;
        }
        final message = switch (state.outcome) {
          AccountOutcome.deleted => l10n.accountDeleted,
          AccountOutcome.deleteUnsure => l10n.accountDeleteUnsure,
          AccountOutcome.sessionEnded => l10n.accountSessionEnded,
          AccountOutcome.offline => l10n.accountOffline,
          AccountOutcome.linked => l10n.accountLinked,
          AccountOutcome.linkFailed => l10n.accountLinkFailed,
          AccountOutcome.alreadyLinked => l10n.accountAlreadyLinked(other),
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

class SignInTakenDialog extends StatelessWidget {
  const new(this.provider, {super.key});

  final String provider;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.signInTakenTitle(provider)),
      content: Text(l10n.signInTakenBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }
}
