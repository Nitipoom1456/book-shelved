import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

typedef LandingPose = ({double dy, double angle, double opacity});

const LandingPose still = (dy: 0, angle: 0, opacity: 1);

class Landing {
  new({
    required this.bookId,
    required TickerProvider vsync,
    required this.reduced,
    this.bought = false,
  }) : open = AnimationController.unbounded(
         vsync: vsync,
         value: reduced ? 1 : 0,
       ),
       fall = AnimationController(vsync: vsync),
       bounce = AnimationController.unbounded(vsync: vsync),
       dip = AnimationController.unbounded(vsync: vsync);

  static const _tiltSalt = 0x1a4d;

  final String bookId;
  final bool reduced;
  final bool bought;
  final AnimationController open;
  final AnimationController fall;
  final AnimationController bounce;
  final AnimationController dip;
  bool falling = false;
  bool landed = false;
  double fallFrom = 0;
  double top = 0;
  double extent = 0;
  TickerFuture? opening;

  double? get ghost => bought ? 1 - fall.value : null;

  double get side =>
      StableSeed.unit(bookId, salt: _tiltSalt) < 0.5 ? -1.0 : 1.0;

  double get startTilt =>
      side * AppMotion.landingFallRotationDegrees * math.pi / 180;

  TickerFuture startOpening() => opening = open.animateWith(
    SpringSimulation(AppMotion.springSoft, 0, 1, 0),
  );

  TickerFuture startFalling() => reduced
      ? fall.animateTo(
          1,
          duration: AppMotion.landingReduced,
          curve: AppMotion.enterCurve,
        )
      : fall.animateTo(
          1,
          duration: AppMotion.landingFall,
          curve: AppMotion.landingFallCurve,
        );

  List<TickerFuture> settle() => [
    bounce.animateWith(_kick(AppMotion.springBouncy, AppMotion.landingBounce)),
    dip.animateWith(
      _kick(AppMotion.springWobble, AppMotion.landingNeighborDip),
    ),
    ?opening,
  ];

  static SpringSimulation _kick(SpringDescription spring, double peak) =>
      SpringSimulation(spring, 0, 0, AppMotion.impulseForPeak(spring, peak));

  late final Listenable motion = Listenable.merge([fall, bounce, dip]);

  LandingPose poseFor(int below, {required double restRotation}) {
    if (below == 0) return _fallingPose(restRotation);
    const weights = AppMotion.landingNeighborWeights;
    if (below < 1 || below > weights.length) return still;
    return (dy: dip.value * weights[below - 1], angle: 0, opacity: 1);
  }

  LandingPose _fallingPose(double restRotation) {
    if (!falling) return (dy: 0, angle: 0, opacity: 0);
    final progress = fall.value;
    if (reduced) {
      return (
        dy: -AppMotion.landingReducedShift * (1 - progress),
        angle: 0,
        opacity: progress.clamp(0.0, 1.0),
      );
    }
    return (
      dy: fallFrom * (1 - progress) + bounce.value,
      angle: (startTilt - restRotation) * (1 - progress),
      opacity: 1,
    );
  }

  void dispose() {
    open.dispose();
    fall.dispose();
    bounce.dispose();
    dip.dispose();
  }
}
