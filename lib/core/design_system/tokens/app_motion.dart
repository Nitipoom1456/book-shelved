import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppMotion {
  static const instant = Duration(milliseconds: 100);
  static const quick = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 250);
  static const emphasized = Duration(milliseconds: 400);
  static const slow = Duration(milliseconds: 600);

  static const standardCurve = Cubic(0.4, 0, 0.2, 1);
  static const emphasizedCurve = Cubic(0.2, 0, 0, 1);
  static const enterCurve = Cubic(0.05, 0.7, 0.1, 1);
  static const exitCurve = Cubic(0.3, 0, 0.8, 0.15);
  static const fallCurve = Cubic(0.55, 0.085, 0.68, 0.53);

  static const restMaxRotationDegrees = 1.5;
  static const restMaxOffset = 12.0;
  static const Duration counterRoll = slow;

  static const wobbleMaxRotationDegrees = 3.0;
  static const wobbleMaxSway = 6.0;
  static const wobbleDragDistance = 160.0;
  static const wobbleFullVelocity = 4000.0;
  static const wobbleFlingImpulse = 18.0;
  static const wobbleLagPerRow = Duration(milliseconds: 12);
  static const wobbleMaxLag = Duration(milliseconds: 96);
  static const wobbleBaseAmplitude = 0.3;
  static const floorShakeMinVelocity = 1000.0;
  static const floorShakeFullVelocity = 4000.0;
  static const floorShakeImpulse = 14.0;
  static const floorSquashPeak = 0.025;

  static const Duration hero = emphasized;
  static const Curve heroCurve = emphasizedCurve;
  static const heroCoverFadeStart = 0.3;
  static const heroCoverFadeEnd = 0.7;
  static const heroBackgroundDelay = Duration(milliseconds: 100);
  static const Duration heroBackgroundFade = standard;
  static const heroContentRise = 16.0;
  static const heroContentStagger = Duration(milliseconds: 40);
  static const Duration heroContentFade = standard;
  static const Duration heroReduced = standard;
  static const Curve heroBackPreviewCurve = Curves.decelerate;

  static const pressJiggleDelay = Duration(milliseconds: 150);
  static const pressLiftDelay = Duration(milliseconds: 450);
  static const Duration jiggle = standard;
  static const jiggleMaxRotationDegrees = 2.0;
  static const jiggleCycles = 2;
  static const liftScale = 1.08;
  static const dragMaxTiltDegrees = 8.0;
  static const dragFullTiltVelocity = 2000.0;
  static const deskHoverScale = 1.02;
  static const Duration deskHover = standard;
  static const Duration deskShake = standard;
  static const deskShakeOffset = 8.0;
  static const deskShakeCycles = 3;
  static const deskLandCoverFadeStart = 0.3;
  static const deskLandCoverFadeEnd = 0.7;
  static const Duration deskSink = standard;
  static const deskSinkOffset = 24.0;
  static const Duration pileCollapseReduced = standard;

  static const focusScale = 1.06;
  static const focusHysteresis = 4.0;
  static const focusLabelShift = 8.0;
  static const Duration focusLabelIn = quick;
  static const Duration focusLabelOut = instant;
  static const Duration focusLabelReduced = quick;
  static const focusHapticInterval = Duration(milliseconds: 60);

  static const Duration landingCamera = emphasized;
  static const Curve landingCameraCurve = emphasizedCurve;
  static const Duration landingFall = emphasized;
  static const Curve landingFallCurve = fallCurve;
  static const landingFallHeight = 120.0;
  static const landingFallRotationDegrees = 6.0;
  static const landingBounce = 8.0;
  static const landingNeighborDip = 3.0;
  static const landingNeighborWeights = [1.0, 0.6, 0.3];
  static const landingWobbleImpulse = 6.0;
  static const Duration landingReduced = standard;
  static const landingReducedShift = 16.0;

  static const smashPixelsPerMeter = 100.0;
  static const smashGravity = 4000.0;
  static const smashStep = Duration(microseconds: 16667);
  static const smashMaxStepsPerFrame = 8;
  static const smashMaxDuration = Duration(milliseconds: 1500);
  static const smashMaxBodies = 30;
  static const smashCheapDrop = 160.0;
  static const smashBuildUp = Duration(milliseconds: 300);
  static const smashLeanDegrees = 3.0;
  static const smashTremorDegrees = 0.6;
  static const smashTremorCycles = 5;
  static const smashSlowStart = Duration(milliseconds: 200);
  static const smashSlowFactor = 0.3;
  static const Curve smashSlowCurve = exitCurve;
  static const smashTipSpin = 3.5;
  static const smashTipMaxArm = 320.0;
  static const smashKick = 900.0;
  static const smashLayers = 3;
  static const smashSpinJitter = 6.0;
  static const smashFrictionLight = 0.5;
  static const smashFrictionHeavy = 0.9;
  static const smashRestitutionLight = 0.3;
  static const smashRestitutionHeavy = 0.08;
  static const smashLinearDamping = 0.4;
  static const smashAngularDamping = 0.6;
  static const smashImpactSpeed = 300.0;
  static const smashImpactFullSpeed = 1800.0;
  static const smashHapticCap = 6;
  static const Duration smashShake = Duration(milliseconds: 320);
  static const smashShakeOffset = 6.0;
  static const smashShakeCycles = 3;
  static const finishTiltDegrees = 6.0;
  static const foilShineTravel = 420.0;
  static const foilShineLean = 12.0;
  static const foilShineTurn = 1.6;
  static const foilShineReach = 0.75;
  static const pileMaxZoom = 2.0;
  static const pileZoomDetailFrom = 0.5;
  static const pileZoomRubber = 0.3;
  static const pileZoomCounterGrow = 1.4;
  static const Duration pileZoomChromeFade = quick;
  static const pileZoomSnap = 0.05;
  static const pileSwipeTurn = 0.35;
  static const pileSwipeFling = 800.0;
  static const pileTurnMaxDegrees = 35.0;
  static const pileTurnDragDistance = 200.0;
  static const pileTurnPerspective = 0.001;
  static const pileTiltGain = 1.0;
  static const pileTiltReturn = Duration(seconds: 1);
  static const pileTiltMaxGap = Duration(milliseconds: 100);
  static const shakeLightAcceleration = 8.0;
  static const shakeHardAcceleration = 20.0;
  static const shakeWindow = Duration(milliseconds: 800);
  static const shakeLightPulses = 2;
  static const shakeHardPulses = 4;
  static const shakeLightGap = Duration(milliseconds: 300);
  static const shakeCooldown = Duration(seconds: 2);
  static const shakeWobbleImpulse = 14.0;

  static const smashMinZoom = 0.4;
  static const smashMaxZoom = 2.0;
  static const smashFitMargin = 24.0;
  static const Duration smashFit = emphasized;
  static const Curve smashFitCurve = emphasizedCurve;
  static const smashDustMax = 60;
  static const smashDustPerLanding = 8;
  static const smashDustLife = Duration(milliseconds: 700);
  static const smashDustSpread = 140.0;
  static const smashDustRadius = 3.0;
  static const smashPagesMax = 4;
  static const smashPageLife = Duration(milliseconds: 1400);
  static const smashPageFall = 90.0;
  static const smashPageSway = 28.0;
  static const smashPageHertz = 1.4;
  static const smashNudgeFactor = 0.25;
  static const smashNudgeMax = 600.0;
  static const smashDropHeight = 120.0;
  static const smashDropRotationDegrees = 15.0;
  static const Duration smashAppear = standard;
  static const Duration smashReduced = standard;
  static const smashGridGap = 12.0;
  static const smashGridMaxRotationDegrees = 2.0;

  static const arrangeStagger = Duration(milliseconds: 16);
  static const arrangeMaxStagger = Duration(milliseconds: 320);
  static const arrangeArc = 48.0;
  static const arrangeArcReach = 240.0;
  static const arrangeStillDistance = 0.5;
  static const arrangeStillAngle = 0.005;
  static const Duration arrangeReduced = standard;
  static const rearrangeJigglePeriod = Duration(milliseconds: 260);
  static const rearrangeJiggleDegrees = 1.5;

  static const splashHoldMin = Duration(milliseconds: 600);
  static const splashHoldMax = Duration(milliseconds: 1200);
  static const splashExit = Duration(milliseconds: 900);
  static const Duration splashGrow = emphasized;
  static const Curve splashGrowCurve = emphasizedCurve;
  static const splashTintDelay = Duration(milliseconds: 120);
  static const splashTint = Duration(milliseconds: 160);
  static const Duration splashBackground = emphasized;
  static const Curve splashBackgroundCurve = standardCurve;
  static const splashRiseDelay = Duration(milliseconds: 120);
  static const splashRiseStagger = Duration(milliseconds: 16);
  static const splashRiseMaxStagger = Duration(milliseconds: 96);
  static const splashRise = 160.0;
  static const Duration splashRiseFade = quick;
  static const Curve splashRiseFadeCurve = enterCurve;
  static const splashLandAt = Duration(milliseconds: 400);
  static const splashLandBounce = 4.0;
  static const splashLandWobble = 0.15;
  static const splashChromeDelay = Duration(milliseconds: 450);
  static const Duration splashChrome = standard;
  static const Curve splashChromeCurve = enterCurve;
  static const Duration splashLogoFade = quick;
  static const Curve splashLogoFadeCurve = exitCurve;
  static const Duration splashReduced = standard;
  static const Curve splashReducedCurve = standardCurve;

  static const gongStrikeScale = 0.97;
  static const Duration gongStrike = instant;
  static const gongSwingDegrees = 2.0;
  static const gongRings = 3;
  static const gongRingStagger = Duration(milliseconds: 120);
  static const Duration gongRing = slow;
  static const gongRingScale = 1.5;
  static const gongRingOpacity = 0.7;
  static const gongButtonsDelay = Duration(milliseconds: 150);
  static const Duration gongButtonsFade = quick;
  static const gongChipDelay = Duration(milliseconds: 400);
  static const gongRatingDelay = Duration(milliseconds: 440);
  static const gongNotesDelay = Duration(milliseconds: 480);
  static const Duration gongRise = standard;
  static const gongRiseOffset = 16.0;
  static const Duration gongReduced = standard;

  static const finishSheetDelay = Duration(milliseconds: 700);
  static const moveIn = Duration(milliseconds: 1600);
  static const Curve moveInCurve = standardCurve;
  static const double moveInBookSpan = 0.45;
  static const moveInScale = 0.2;
  static const moveInFadeFrom = 0.7;
  static const moveInTiltDegrees = 10.0;
  static const moveInRestOffset = 8.0;

  static const Duration shelfFlight = slow;
  static const Curve shelfFlightCurve = emphasizedCurve;
  static const shelfFlightScale = 0.6;
  static const shelfFlightArc = 80.0;
  static const shelfRing = Duration(milliseconds: 1200);

  static const foundRing = Duration(milliseconds: 1200);
  static const foundRingPulses = 1.5;

  static const Duration goalRing = counterRoll;
  static const Duration goalChart = slow;
  static const Curve goalChartCurve = emphasizedCurve;

  static const wrappedSlide = Duration(seconds: 6);
  static const Duration wrappedCount = slow;
  static const Curve wrappedCountCurve = emphasizedCurve;
  static const wrappedLineStagger = Duration(milliseconds: 60);
  static const Duration wrappedLineFade = standard;
  static const Curve wrappedLineCurve = enterCurve;
  static const wrappedLineRise = 12.0;
  static const Duration wrappedReduced = standard;

  static const exploreTurn = 0.35;
  static const exploreFling = 800.0;
  static const exploreTiltDegrees = 12.0;
  static const exploreTiltReach = 0.5;
  static const explorePeek = 0.94;
  static const Duration exploreFlight = standard;
  static const Curve exploreFlightCurve = enterCurve;
  static const exploreFlightReach = 1.6;
  static const Duration exploreReduced = standard;
  static const exploreToast = Duration(seconds: 4);

  static const Duration coverFade = quick;
  static const Curve coverFadeCurve = standardCurve;

  static const springSoft = SpringDescription(
    mass: 1,
    stiffness: 180,
    damping: 22,
  );
  static const springBouncy = SpringDescription(
    mass: 1,
    stiffness: 260,
    damping: 14,
  );
  static const springSnappy = SpringDescription(
    mass: 1,
    stiffness: 600,
    damping: 46,
  );
  static const springWobble = SpringDescription(
    mass: 1,
    stiffness: 140,
    damping: 9,
  );
  static const springCalm = SpringDescription(
    mass: 1,
    stiffness: 300,
    damping: 35,
  );

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static double impulseForPeak(SpringDescription spring, double peak) {
    final unit = SpringSimulation(spring, 0, 0, 1);
    var highest = 0.0;
    for (var ms = 1; ms <= _impulseHorizonMs; ms++) {
      highest = math.max(highest, unit.x(ms / 1000));
    }
    return peak / highest;
  }

  static const _impulseHorizonMs = 2000;

  static SpringDescription spring(
    BuildContext context,
    SpringDescription wanted,
  ) => reduceMotion(context) ? springCalm : wanted;
}
