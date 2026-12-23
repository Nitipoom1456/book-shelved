import 'dart:math';

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:material_ui/material_ui.dart';

final class Snowfall {
  new();

  static const designWidth = 390.0;

  final _flakes = Particles(110, seed: 25);
  final _dot = Paint();

  void paint(Canvas canvas, Size size, double seconds, Color color) {
    final unit = size.width / designWidth;
    for (var i = 0; i < _flakes.count; i++) {
      final kind = _flakes.value(i, 3);
      final phase = _flakes.value(i, 2) * 2 * pi;
      final fall = between(0.05, 0.09, _flakes.value(i, 1));
      final y = wrap(_flakes.value(i, 2) + seconds * fall) * size.height;
      final sway = sin(
        seconds * between(0.4, 0.9, _flakes.value(i, 1)) + phase,
      );
      final center = Offset(
        _flakes.value(i, 0) * size.width + sway * between(6, 18, kind) * unit,
        y,
      );
      if (kind > 0.86) {
        final radius = between(3, 4, kind) * unit;
        _dot.color = color.withValues(alpha: 0.22);
        canvas.drawCircle(center, radius * 1.7, _dot);
        _dot.color = color.withValues(alpha: 0.6);
        canvas.drawCircle(center, radius, _dot);
      } else {
        final radius = (kind > 0.55 ? 2.4 : 1.5) * unit;
        _dot.color = color.withValues(
          alpha: between(0.75, 0.95, _flakes.value(i, 1)),
        );
        canvas.drawCircle(center, radius, _dot);
      }
    }
  }
}
