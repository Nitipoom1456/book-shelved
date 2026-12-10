import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

abstract final class SpineAging {
  static const cleanDays = 30;
  static const fullDays = 730;
  static const maxFade = 0.35;
  static const maxDustSpecks = 40;
  static const dustBand = 3.0;
  static const minSpeckRadius = 0.4;
  static const maxSpeckRadius = 1.0;
  static const dustFilmHeight = 1.5;
  static const dustFilmOpacity = 0.6;

  static double of(DateTime since, DateTime now) {
    final days = now.difference(since).inMinutes / Duration.minutesPerDay;
    if (days <= cleanDays) return 0;
    final t = ((days - cleanDays) / (fullDays - cleanDays)).clamp(0.0, 1.0);
    return 1 - (1 - t) * (1 - t);
  }

  static List<({Offset center, double radius})> dust(int seed, Size size) {
    final random = math.Random(seed);
    return [
      for (var i = 0; i < maxDustSpecks; i++)
        (
          center: Offset(
            random.nextDouble() * size.width,
            math.pow(random.nextDouble(), 2) * dustBand,
          ),
          radius:
              minSpeckRadius +
              random.nextDouble() * (maxSpeckRadius - minSpeckRadius),
        ),
    ];
  }
}
