import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/design_system/brand/google_button.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/account/account_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class SignInSheet extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AccountCubit(context.read()),
      child: BlocListener<AccountCubit, AccountState>(
        listenWhen: (_, state) => state.outcome == AccountOutcome.signedIn,
        listener: (context, _) => Navigator.of(context).pop(true),
        child: const _SignIn(),
      ),
    );
  }
}

class _SignIn extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final state = context.watch<AccountCubit>().state;
    final cubit = context.read<AccountCubit>();
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          spacing.screenMargin,
          0,
          spacing.screenMargin,
          spacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing.md,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.signInTitle,
                style: typography.displayTitle.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            Text(
              l10n.signInBody,
              style: typography.body.copyWith(color: colors.textSecondary),
            ),
            SizedBox(height: spacing.xs),
            for (final provider in SignInProvider.values)
              if (state.providers.contains(provider))
                _ProviderButton(
                  provider,
                  onPressed: state.busy ? null : () => cubit.signIn(provider),
                ),
            _Status(state),
          ],
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const new(this.provider, {required this.onPressed});

  final SignInProvider provider;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final height = MediaQuery.textScalerOf(context)
        .scale(AppSizes.signInButtonHeight)
        .clamp(AppSizes.signInButtonHeight, AppSizes.signInButtonMaxHeight);
    return MediaQuery.withNoTextScaling(
      child: switch (provider) {
        SignInProvider.apple => SignInWithAppleButton(
          text: l10n.signInWithApple,
          height: height,
          borderRadius: BorderRadius.circular(AppRadii.of(context).full),
          style: Theme.of(context).brightness == Brightness.dark
              ? SignInWithAppleButtonStyle.white
              : SignInWithAppleButtonStyle.black,
          onPressed: onPressed,
        ),
        SignInProvider.google => GoogleButton(
          label: l10n.signInWithGoogle,
          height: height,
          onPressed: onPressed,
        ),
      },
    );
  }
}

class _Status extends StatelessWidget {
  const new(this.state);

  final AccountState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = switch (state.outcome) {
      AccountOutcome.offline => l10n.accountOffline,
      AccountOutcome.signInFailed => l10n.signInFailed,
      _ => null,
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.inlineSpinner),
      child: Center(
        child: switch (failure) {
          _ when state.busy => SizedBox.square(
            dimension: AppSizes.inlineSpinner,
            child: CircularProgressIndicator(
              strokeWidth: AppSizes.inlineSpinnerStroke,
              semanticsLabel: l10n.signInBusy,
            ),
          ),
          final failure? => Semantics(
            liveRegion: true,
            child: Text(
              failure,
              textAlign: TextAlign.center,
              style: AppTypography.of(context).bodySecondary
                  .copyWith(color: AppColors.of(context).stateDanger),
            ),
          ),
          null => null,
        },
      ),
    );
  }
}
