import 'dart:async';

import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:book_shelved/features/account/account_cubit.dart';
import 'package:book_shelved/features/account/move_in_stage.dart';
import 'package:book_shelved/features/account/provider_name.dart';
import 'package:book_shelved/features/paywall/paywall_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PaywallPage extends StatelessWidget {
  const new({
    this.terms = const String.fromEnvironment('TERMS_URL'),
    this.privacy = const String.fromEnvironment('PRIVACY_URL'),
    super.key,
  });

  final String terms;
  final String privacy;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => AccountCubit(context.read())),
        BlocProvider(
          create: (context) =>
              PaywallCubit(context.read(), context.read(), context.read()),
        ),
      ],
      child: BlocListener<PaywallCubit, PaywallState>(
        listenWhen: (before, state) => !before.owned && state.owned,
        listener: (context, _) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(context.l10n.paywallThanks)));
          context.go('/');
        },
        child: _Paywall(
          terms: Uri.tryParse(terms),
          privacy: Uri.tryParse(privacy),
        ),
      ),
    );
  }
}

class _Paywall extends StatelessWidget {
  const new({required this.terms, required this.privacy});

  final Uri? terms;
  final Uri? privacy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final books = context.select<PaywallCubit, int>(
      (c) => c.state.books.length,
    );
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.screenMargin,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (books > 0) ...[
                        MoveInStage(
                          books: context.read<PaywallCubit>().state.books,
                          progress: 0,
                        ),
                        SizedBox(height: spacing.xl),
                      ],
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.paywallTitle,
                          style: typography.displayTitle.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      SizedBox(height: spacing.sm),
                      Text(
                        l10n.paywallBody,
                        style: typography.body.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      SizedBox(height: spacing.lg),
                      const _Benefits(),
                      SizedBox(height: spacing.sm),
                      _Links(terms: terms, privacy: privacy),
                    ],
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight / 2),
                child: const SingleChildScrollView(
                  reverse: true,
                  child: _Buy(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Benefits extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final benefits = [
      (Icons.cloud_done_rounded, l10n.paywallSync, l10n.paywallSyncHint),
      (Icons.layers_rounded, l10n.paywallPiles, l10n.paywallPilesHint),
      (Icons.wb_twilight_rounded, l10n.paywallThemes, l10n.paywallThemesHint),
      (Icons.palette_rounded, l10n.paywallMine, l10n.paywallMineHint),
      (Icons.auto_awesome_rounded, l10n.paywallSpines, l10n.paywallSpinesHint),
      (Icons.flag_rounded, l10n.paywallGoals, l10n.paywallGoalsHint),
      (Icons.widgets_rounded, l10n.paywallWidget, l10n.paywallWidgetHint),
      (Icons.style_rounded, l10n.paywallExplore, l10n.paywallExploreHint),
    ];
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (icon, title, hint) in benefits)
              MergeSemantics(
                child: ListTile(
                  leading: Icon(icon, color: colors.accentPickle),
                  title: Text(title),
                  subtitle: Text(hint),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Links extends StatelessWidget {
  const new({required this.terms, required this.privacy});

  final Uri? terms;
  final Uri? privacy;

  Future<void> _signIn(BuildContext context) async {
    final paywall = context.read<PaywallCubit>();
    final signedIn = await context.push<bool>('/sign-in') ?? false;
    if (signedIn && paywall.state.owned && context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = context.watch<AccountCubit>().state;
    final state = context.watch<PaywallCubit>().state;
    final links = {l10n.paywallTerms: terms, l10n.paywallPrivacy: privacy};
    final user = account.user;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (user != null)
          SizedBox(
            width: double.infinity,
            child: Text(
              user.describe(l10n),
              textAlign: TextAlign.center,
              style: AppTypography.of(context).bodySecondary
                  .copyWith(color: AppColors.of(context).textSecondary),
            ),
          ),
        if (account.canSignIn)
          TextButton(
            onPressed: state.busy ? null : () => _signIn(context),
            child: Text(l10n.paywallSignIn),
          ),
        if (state.isOpen && !state.owned)
          TextButton(
            onPressed: state.busy
                ? null
                : () => _afterSignIn(
                    context,
                    context.read<PaywallCubit>().restore,
                  ),
            child: Text(l10n.paywallRestore),
          ),
        for (final MapEntry(key: label, value: link) in links.entries)
          if (link != null && link.hasScheme)
            TextButton(
              onPressed: () => context.read<Bookstores>().open(link),
              child: Text(label),
            ),
      ],
    );
  }
}

Future<void> _afterSignIn(
  BuildContext context,
  Future<void> Function() action,
) async {
  final signedIn =
      context.read<AccountCubit>().state.user != null ||
      (await context.push<bool>('/sign-in') ?? false);
  if (signedIn) await action();
}

class _Buy extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final state = context.watch<PaywallCubit>().state;
    final cubit = context.read<PaywallCubit>();
    final style = AppTypography.of(context).bodySecondary;
    final note = _note(l10n, state);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.screenMargin,
        spacing.md,
        spacing.screenMargin,
        spacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing.sm,
        children: [
          if (note != null)
            Semantics(
              liveRegion: true,
              child: Text(
                note,
                textAlign: TextAlign.center,
                style: style.copyWith(color: colors.textPrimary),
              ),
            ),
          FilledButton(
            onPressed: !state.isOpen || state.owned || state.busy
                ? null
                : state.price == null
                ? cubit.loadPrice
                : () => _afterSignIn(context, cubit.buy),
            child: state.busy
                ? SizedBox.square(
                    dimension: AppSizes.inlineSpinner,
                    child: CircularProgressIndicator(
                      strokeWidth: AppSizes.inlineSpinnerStroke,
                      semanticsLabel: l10n.paywallBusy,
                    ),
                  )
                : Text(_label(l10n, state), textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  static String _label(AppLocalizations l10n, PaywallState state) =>
      switch (state) {
        PaywallState(owned: true) => l10n.paywallOwned,
        PaywallState(isOpen: false) => l10n.paywallSoon,
        PaywallState(:final price?) => l10n.paywallBuy(price),
        _ => l10n.paywallRetry,
      };

  static String? _note(AppLocalizations l10n, PaywallState state) {
    if (state.owned || !state.isOpen || state.busy) return null;
    return switch (state.answer) {
      (task: _, outcome: PurchaseOutcome.pending) => l10n.paywallPending,
      (task: _, outcome: PurchaseOutcome.offline) => l10n.paywallOffline,
      (task: _, outcome: PurchaseOutcome.nothingToRestore) =>
        l10n.paywallNothingToRestore,
      (task: PaywallTask.restore, outcome: PurchaseOutcome.failed) =>
        l10n.paywallRestoreFailed,
      (task: _, outcome: PurchaseOutcome.failed) => l10n.paywallFailed,
      _ when state.price == null => l10n.paywallNoPrice,
      _ => null,
    };
  }
}
