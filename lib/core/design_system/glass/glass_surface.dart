import 'dart:ui';

import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:material_ui/material_ui.dart';

class GlassSurface extends StatelessWidget {
  const new({
    required this.child,
    this.borderRadius,
    this.noise = true,
    super.key,
  });

  static const blurSigma = 12.0;
  static const noiseOpacity = 0.04;
  static const noiseAsset = 'assets/textures/noise.png';

  final Widget child;
  final BorderRadius? borderRadius;
  final bool noise;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius =
        borderRadius ?? BorderRadius.circular(AppRadii.of(context).md);
    final border = Border.all(color: colors.borderGlass);

    return switch (GlassQualityScope.of(context)) {
      GlassQuality.solid => DecoratedBox(
        decoration: BoxDecoration(
          color: colors.bgGlassSolid,
          borderRadius: radius,
          border: border,
          boxShadow: AppElevation.of(context).low,
        ),
        child: child,
      ),
      GlassQuality.blur => ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.bgGlass,
              borderRadius: radius,
              border: border,
              image: noise
                  ? const DecorationImage(
                      image: AssetImage(noiseAsset),
                      repeat: ImageRepeat.repeat,
                      opacity: noiseOpacity,
                    )
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    };
  }
}
