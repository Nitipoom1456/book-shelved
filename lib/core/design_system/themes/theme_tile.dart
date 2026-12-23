import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

class ThemeTile extends StatelessWidget {
  const new({
    required this.label,
    required this.onTap,
    required this.child,
    this.selected = false,
    this.note,
    this.size = const Size(
      AppSizes.themePreviewWidth,
      AppSizes.themePreviewHeight,
    ),
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool selected;
  final String? note;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final radius = BorderRadius.circular(AppRadii.of(context).md);
    return Semantics(
      button: true,
      selected: selected,
      label: [label, ?note].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size.width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.of(context).xs,
            children: [
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: selected
                        ? colors.accentPrimary
                        : colors.borderSubtle,
                    width: selected ? AppSizes.selectedRing : AppSizes.hairline,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: SizedBox.fromSize(size: size, child: child),
                ),
              ),
              Text(
                label,
                style: typography.labelMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              if (note case final note?)
                Text(
                  note,
                  style: typography.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
