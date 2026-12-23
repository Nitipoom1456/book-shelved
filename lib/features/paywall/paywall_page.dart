import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/account/account_cubit.dart';
import 'package:book_shelved/features/account/provider_name.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PaywallPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AccountCubit(context.read()),
      child: const _Paywall(),
    );
  }
}

class _Paywall extends StatelessWidget {
  const new();

  Future<void> _signIn(BuildContext context) async {
    final entitlements = context.read<EntitlementService>();
    final signedIn = await context.push<bool>('/sign-in') ?? false;
    if (signedIn && entitlements.canSync && context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountCubit>().state;
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(spacing.screenMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing.lg,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.paywallTitle,
                  style: typography.displayTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Text(
                l10n.paywallBody,
                style: typography.body.copyWith(color: colors.textSecondary),
              ),
              const Spacer(),
              FilledButton(onPressed: null, child: Text(l10n.paywallSoon)),
              if (account.user case final user?)
                Text(
                  l10n.accountSignedInWith(user.provider.label),
                  textAlign: TextAlign.center,
                  style: typography.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              if (account.canSignIn)
                TextButton(
                  onPressed: () => _signIn(context),
                  child: Text(l10n.paywallSignIn),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(l10n.lifetimeNotNow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
