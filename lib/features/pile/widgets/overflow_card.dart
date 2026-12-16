import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class OverflowCard extends StatelessWidget {
  const new({required this.cap, required this.onClose, super.key});

  static const seeLifetimeKey = Key('overflow-see-lifetime');

  final int? cap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final cap = this.cap;
    return AnimatedSize(
      duration: AppMotion.standard,
      curve: AppMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: cap == null
          ? const SizedBox(width: double.infinity)
          : _Card(cap: cap, onClose: onClose),
    );
  }
}

class _Card extends StatelessWidget {
  const new({required this.cap, required this.onClose});

  final int cap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    return Semantics(
      container: true,
      child: GlassSurface(
        tint: colors.accentPrimary,
        child: Padding(
          padding: EdgeInsets.only(left: spacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: spacing.xs,
                    children: [
                      Text(
                        l10n.overflowTitle,
                        style: typography.labelMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.overflowBody(cap),
                        style: typography.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      TextButton(
                        key: OverflowCard.seeLifetimeKey,
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () => context.push<void>('/paywall'),
                        child: Text(l10n.lifetimeSee),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                tooltip: l10n.overflowDismiss,
                icon: Icon(Icons.close_rounded, color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
