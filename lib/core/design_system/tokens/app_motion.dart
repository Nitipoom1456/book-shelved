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

  static SpringDescription spring(
    BuildContext context,
    SpringDescription wanted,
  ) => reduceMotion(context) ? springCalm : wanted;
}
