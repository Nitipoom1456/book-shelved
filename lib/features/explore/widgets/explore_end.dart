import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_state.dart';
import 'package:book_shelved/features/explore/widgets/explore_card_view.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:material_ui/material_ui.dart';

class ExploreEnd extends StatelessWidget {
  const new({
    required this.state,
    required this.onUpgrade,
    required this.onRetry,
    required this.onLeave,
    super.key,
  });

  static const upgradeKey = Key('explore-upgrade');
  static const retryKey = Key('explore-retry');
  static const leaveKey = Key('explore-to-pile');

  final ExploreState state;
  final VoidCallback onUpgrade;
  final VoidCallback onRetry;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final pile = state.wishPile?.label(l10n) ?? l10n.pileWishlistName;
    final limit = state.limitReached ? state.perDay : null;
    final (title, body, action) = switch ((limit, state.offline)) {
      (final limit?, _) => (
        l10n.exploreLimitTitle(limit),
        l10n.exploreLimitBody(pile),
        FilledButton(
          key: upgradeKey,
          onPressed: onUpgrade,
          child: Text(l10n.exploreUpgrade, textAlign: TextAlign.center),
        ),
      ),
      (null, true) => (
        l10n.exploreOfflineEnd,
        null,
        FilledButton(
          key: retryKey,
          onPressed: onRetry,
          child: Text(l10n.exploreRetry),
        ),
      ),
      (null, false) => (l10n.exploreDoneTitle, l10n.exploreDoneBody, null),
    };
    return ExploreCardFrame(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (limit != null)
                ExcludeSemantics(
                  child: Text(
                    '$limit',
                    style: typography.heroNumber.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              SizedBox(height: spacing.md),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  title,
                  style: typography.bookTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (body != null) ...[
                SizedBox(height: spacing.sm),
                Text(
                  body,
                  style: typography.body.copyWith(color: colors.textSecondary),
                ),
              ],
              SizedBox(height: spacing.xl),
              if (action != null) ...[action, SizedBox(height: spacing.sm)],
              TextButton(
                key: leaveKey,
                onPressed: onLeave,
                child: Text(l10n.exploreGoToPile(pile)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
