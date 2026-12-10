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
    this.tint,
    this.edge = true,
    super.key,
  });

  static const blurSigma = 12.0;
  static const noiseOpacity = 0.04;
  static const noiseAsset = 'assets/textures/noise.png';
  static const tintOpacity = 0.24;

  final Widget child;
  final BorderRadius? borderRadius;
  final bool noise;
  final Color? tint;
  final bool edge;

  Color _tinted(Color glass) => switch (tint) {
    final tint? => Color.alphaBlend(
      tint.withValues(alpha: tint.a * tintOpacity),
      glass,
    ),
    null => glass,
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius =
        borderRadius ?? BorderRadius.circular(AppRadii.of(context).md);
    final border = edge ? Border.all(color: colors.borderGlass) : null;

    return switch (GlassQualityScope.of(context)) {
      GlassQuality.solid => DecoratedBox(
        decoration: BoxDecoration(
          color: _tinted(colors.bgGlassSolid),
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
              color: _tinted(colors.bgGlass),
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
