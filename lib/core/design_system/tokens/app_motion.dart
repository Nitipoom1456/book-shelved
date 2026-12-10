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
