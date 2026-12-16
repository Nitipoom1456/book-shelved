import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class PaywallPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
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
