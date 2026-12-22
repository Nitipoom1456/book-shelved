import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void closeWrapped(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/');
  }
}

class WrappedHeader extends StatelessWidget {
  const new({required this.year, required this.tint, super.key});

  final int year;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final full = BorderRadius.circular(AppRadii.of(context).full);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: GlassSurface(
            tint: tint,
            borderRadius: full,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.sm,
              ),
              child: Text(
                context.l10n.wrappedPill('$year'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.of(context).labelMedium
                    .copyWith(color: colors.textPrimary),
              ),
            ),
          ),
        ),
        GlassSurface(
          tint: tint,
          borderRadius: full,
          child: SizedBox.square(
            dimension: AppSizes.glassIconButton,
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              color: colors.textPrimary,
              onPressed: () => closeWrapped(context),
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      ],
    );
  }
}

class WrappedPillButton extends StatelessWidget {
  const new({
    required this.label,
    required this.tint,
    required this.onPressed,
    this.icon,
    this.busy = false,
    super.key,
  });

  final String label;
  final Color tint;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final full = BorderRadius.circular(AppRadii.of(context).full);
    final icon = this.icon;
    return GlassSurface(
      tint: tint,
      borderRadius: full,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: full,
          onTap: busy ? null : onPressed,
          child: Semantics(
            button: true,
            enabled: !busy,
            child: SizedBox(
              height: AppSizes.wrappedShareButton,
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: spacing.sm,
                children: [
                  if (busy)
                    SizedBox.square(
                      dimension: AppSizes.inlineSpinner,
                      child: CircularProgressIndicator(
                        strokeWidth: AppSizes.inlineSpinnerStroke,
                        color: colors.textPrimary,
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, color: colors.textPrimary),
                  Text(
                    label,
                    style: AppTypography.of(context).labelMedium
                        .copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
