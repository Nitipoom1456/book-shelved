import 'dart:math';

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

double contrastBetween(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (max(first, second) + 0.05) / (min(first, second) + 0.05);
}

final class ReadableBackground extends BackgroundPainter {
  new(this.scene, {this.leastVeil = 0});

  static const minContrast = 4.5;
  static const double _target = minContrast + 0.05;
  static const _step = 0.05;

  final BackgroundPainter scene;
  final double leastVeil;

  (AppColors, double)? _known;

  @override
  bool get moves => scene.moves;

  @override
  Future<void> prepare() => scene.prepare();

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  }) {
    scene.paint(
      canvas,
      size,
      colors,
      seconds,
      safeTop: safeTop,
      floorInset: floorInset,
    );
    final veil = veilFor(colors);
    if (veil == 0) return;
    canvas.drawColor(
      colors.bgCanvas.withValues(alpha: veil),
      BlendMode.srcOver,
    );
  }

  @override
  List<Color> tones(AppColors colors) => _under(veilFor(colors), colors);

  double veilFor(AppColors colors) {
    if (_known case (final known, final veil) when identical(known, colors)) {
      return veil;
    }
    var veil = leastVeil;
    while (veil < 1 && !_under(veil, colors).every((t) => _reads(t, colors))) {
      veil = min(1, veil + _step);
    }
    _known = (colors, veil);
    return veil;
  }

  List<Color> _under(double veil, AppColors colors) => [
    for (final tone in scene.tones(colors))
      Color.alphaBlend(colors.bgCanvas.withValues(alpha: veil), tone),
  ];

  static bool _reads(Color tone, AppColors colors) {
    final grounds = [
      tone,
      Color.alphaBlend(colors.bgGlass, tone),
      Color.alphaBlend(colors.bgGlassSolid, tone),
    ];
    return grounds.every(
      (ground) =>
          contrastBetween(colors.textPrimary, ground) >= _target &&
          contrastBetween(colors.textSecondary, ground) >= _target,
    );
  }
}
