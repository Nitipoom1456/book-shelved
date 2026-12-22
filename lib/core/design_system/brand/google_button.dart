import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

class GoogleButton extends StatelessWidget {
  const new({
    required this.label,
    required this.height,
    required this.onPressed,
    super.key,
  });

  static const _fill = Color(0xFFFFFFFF);
  static const _stroke = Color(0xFF747775);
  static const _ink = Color(0xFF1F1F1F);

  static const _labelScale = 0.43;

  final String label;
  final double height;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: _fill,
        foregroundColor: _ink,
        side: const BorderSide(color: _stroke),
        minimumSize: Size.fromHeight(height),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpacing.of(context).sm,
        children: [
          Image.asset(
            'assets/brand/google_g.png',
            width: AppSizes.googleMark,
            height: AppSizes.googleMark,
            excludeFromSemantics: true,
          ),
          Flexible(
            child: Text(
              label,
              style: AppTypography.of(context).labelMedium
                  .copyWith(fontSize: height * _labelScale),
            ),
          ),
        ],
      ),
    );
  }
}
