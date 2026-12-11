import 'dart:math' as math;

import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

enum SplashExit { grow, fade }

typedef SplashRow = ({double dy, double opacity});

class SplashTimeline {
  const new grow({required this.books}) : exit = SplashExit.grow;

  const new fade() : exit = SplashExit.fade, books = 0;

  static const SplashRow still = (dy: 0, opacity: 1);

  static final double _landImpulse = AppMotion.impulseForPeak(
    AppMotion.springBouncy,
    AppMotion.splashLandBounce,
  );

  final SplashExit exit;
  final int books;

  bool get grows => exit == SplashExit.grow;

  Duration get length => grows ? AppMotion.splashExit : AppMotion.splashReduced;

  bool isDone(Duration t) => t >= length;

  double background(Duration t) => grows
      ? _eased(
          t,
          Duration.zero,
          AppMotion.splashBackground,
          AppMotion.splashBackgroundCurve,
        )
      : 1;

  double chrome(Duration t) => grows
      ? _eased(
          t,
          AppMotion.splashChromeDelay,
          AppMotion.splashChrome,
          AppMotion.splashChromeCurve,
        )
      : 1;

  double grow(Duration t) =>
      _eased(t, Duration.zero, AppMotion.splashGrow, AppMotion.splashGrowCurve);

  double tint(Duration t) =>
      _progress(t, AppMotion.splashTintDelay, AppMotion.splashTint);

  double logoOpacity(int book, Duration t) {
    if (book < books && book < BrandMark.bookCount) return 1;
    return 1 -
        _eased(
          t,
          Duration.zero,
          AppMotion.splashLogoFade,
          AppMotion.splashLogoFadeCurve,
        );
  }

  double cover(Duration t) => grows
      ? 1
      : 1 -
            _eased(
              t,
              Duration.zero,
              AppMotion.splashReduced,
              AppMotion.splashReducedCurve,
            );

  bool handedOff(Duration t) => t >= AppMotion.splashGrow;

  bool landed(Duration t) => t >= AppMotion.splashLandAt;

  double landingDip(Duration t) {
    if (!grows || !landed(t)) return 0;
    return SpringSimulation(
      AppMotion.springBouncy,
      0,
      0,
      _landImpulse,
    ).x(_seconds(t - AppMotion.splashLandAt));
  }

  SplashRow row(int row, Duration t) {
    if (!grows) return still;
    final dip = landingDip(t);
    if (row < books) return (dy: dip, opacity: handedOff(t) ? 1 : 0);
    final start = riseStart(row);
    if (t < start) return (dy: AppMotion.splashRise + dip, opacity: 0);
    final risen = SpringSimulation(
      AppMotion.springSoft,
      0,
      1,
      0,
    ).x(_seconds(t - start));
    return (
      dy: AppMotion.splashRise * (1 - risen) + dip,
      opacity: _eased(
        t,
        start,
        AppMotion.splashRiseFade,
        AppMotion.splashRiseFadeCurve,
      ),
    );
  }

  Duration riseStart(int row) {
    final stagger = AppMotion.splashRiseStagger * math.max(0, row - books);
    return AppMotion.splashRiseDelay +
        (stagger > AppMotion.splashRiseMaxStagger
            ? AppMotion.splashRiseMaxStagger
            : stagger);
  }

  static double _progress(Duration t, Duration start, Duration length) =>
      ((t - start).inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);

  static double _eased(
    Duration t,
    Duration start,
    Duration length,
    Curve curve,
  ) => curve.transform(_progress(t, start, length));

  static double _seconds(Duration t) =>
      t.inMicroseconds / Duration.microsecondsPerSecond;
}
