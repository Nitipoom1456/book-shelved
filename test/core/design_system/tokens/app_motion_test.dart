import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _dampingRatio(SpringDescription s) =>
    s.damping / (2 * math.sqrt(s.stiffness * s.mass));

void main() {
  test('durations match the motion spec', () {
    expect(
      {
        'instant': AppMotion.instant,
        'quick': AppMotion.quick,
        'standard': AppMotion.standard,
        'emphasized': AppMotion.emphasized,
        'slow': AppMotion.slow,
      },
      {
        'instant': const Duration(milliseconds: 100),
        'quick': const Duration(milliseconds: 150),
        'standard': const Duration(milliseconds: 250),
        'emphasized': const Duration(milliseconds: 400),
        'slow': const Duration(milliseconds: 600),
      },
    );
  });

  test('curves match the motion spec', () {
    final curves = {
      'standard': (AppMotion.standardCurve, [0.4, 0.0, 0.2, 1.0]),
      'emphasized': (AppMotion.emphasizedCurve, [0.2, 0.0, 0.0, 1.0]),
      'enter': (AppMotion.enterCurve, [0.05, 0.7, 0.1, 1.0]),
      'exit': (AppMotion.exitCurve, [0.3, 0.0, 0.8, 0.15]),
      'fall': (AppMotion.fallCurve, [0.55, 0.085, 0.68, 0.53]),
    };
    for (final MapEntry(key: name, value: (curve, points)) in curves.entries) {
      expect([curve.a, curve.b, curve.c, curve.d], points, reason: name);
    }
  });

  test('springs match the motion spec', () {
    final springs = {
      'springSoft': (AppMotion.springSoft, 180.0, 22.0, 0.82),
      'springBouncy': (AppMotion.springBouncy, 260.0, 14.0, 0.43),
      'springSnappy': (AppMotion.springSnappy, 600.0, 46.0, 0.94),
      'springWobble': (AppMotion.springWobble, 140.0, 9.0, 0.38),
      'springCalm': (AppMotion.springCalm, 300.0, 35.0, 1.01),
    };
    for (final MapEntry(key: name, value: (spring, stiffness, damping, ratio))
        in springs.entries) {
      expect(spring.mass, 1, reason: name);
      expect(spring.stiffness, stiffness, reason: name);
      expect(spring.damping, damping, reason: name);
      expect(_dampingRatio(spring), closeTo(ratio, 0.005), reason: name);
    }
  });

  test('rest pose and counter roll match the motion spec', () {
    expect(AppMotion.restMaxRotationDegrees, 1.5);
    expect(AppMotion.restMaxOffset, 12);
    expect(AppMotion.counterRoll, AppMotion.slow);
  });

  test('drag to desk matches the motion spec', () {
    expect(AppMotion.pressJiggleDelay, const Duration(milliseconds: 150));
    expect(AppMotion.pressLiftDelay, const Duration(milliseconds: 450));
    expect(AppMotion.jiggle, AppMotion.standard);
    expect(AppMotion.jiggleMaxRotationDegrees, 2);
    expect(AppMotion.jiggleCycles, 2);
    expect(AppMotion.liftScale, 1.08);
    expect(AppMotion.dragMaxTiltDegrees, 8);
    expect(AppMotion.dragFullTiltVelocity, 2000);
    expect(AppMotion.deskHoverScale, 1.02);
    expect(AppMotion.deskHover, AppMotion.standard);
    expect(AppMotion.deskShake, AppMotion.standard);
    expect(AppMotion.deskShakeOffset, 8);
    expect(AppMotion.deskShakeCycles, 3);
    expect(AppMotion.deskLandCoverFadeStart, 0.3);
    expect(AppMotion.deskLandCoverFadeEnd, 0.7);
    expect(AppMotion.deskSink, AppMotion.standard);
    expect(AppMotion.deskSinkOffset, 24);
    expect(AppMotion.pileCollapseReduced, AppMotion.standard);
    expect(AppMotion.focusScale, 1.06);
    expect(AppMotion.focusHysteresis, 4);
    expect(AppMotion.focusLabelShift, 8);
    expect(AppMotion.focusLabelIn, AppMotion.quick);
    expect(AppMotion.focusLabelOut, AppMotion.instant);
    expect(AppMotion.focusLabelReduced, AppMotion.quick);
    expect(AppMotion.focusHapticInterval, const Duration(milliseconds: 60));
    expect(AppMotion.landingCamera, AppMotion.emphasized);
    expect(AppMotion.landingCameraCurve, AppMotion.emphasizedCurve);
    expect(AppMotion.landingFall, AppMotion.emphasized);
    expect(AppMotion.landingFallCurve, AppMotion.fallCurve);
    expect(AppMotion.landingFallHeight, 120);
    expect(AppMotion.landingFallRotationDegrees, 6);
    expect(AppMotion.landingBounce, 8);
    expect(AppMotion.landingNeighborDip, 3);
    expect(AppMotion.landingNeighborWeights, [1, 0.6, 0.3]);
    expect(AppMotion.landingWobbleImpulse, 6);
    expect(AppMotion.landingReduced, AppMotion.standard);
    expect(AppMotion.landingReducedShift, 16);
  });

  test('springCalm never overshoots', () {
    final simulation = SpringSimulation(AppMotion.springCalm, 0, 1, 0);
    var t = 0.0;
    while (t < 2) {
      expect(simulation.x(t), lessThanOrEqualTo(1.0 + 1e-9));
      t += 1 / 240;
    }
  });

  group('spring', () {
    Future<SpringDescription> springIn(
      WidgetTester tester, {
      required bool disableAnimations,
      required SpringDescription wanted,
    }) async {
      late SpringDescription found;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Builder(
            builder: (context) {
              found = AppMotion.spring(context, wanted);
              return const SizedBox();
            },
          ),
        ),
      );
      return found;
    }

    testWidgets('returns the wanted spring normally', (tester) async {
      final found = await springIn(
        tester,
        disableAnimations: false,
        wanted: AppMotion.springBouncy,
      );
      expect(found, same(AppMotion.springBouncy));
    });

    testWidgets('returns springCalm when reduce motion is on', (tester) async {
      final found = await springIn(
        tester,
        disableAnimations: true,
        wanted: AppMotion.springBouncy,
      );
      expect(found, same(AppMotion.springCalm));
    });
  });

  testWidgets('reduceMotion follows the platform setting', (tester) async {
    late bool reduced;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            reduced = AppMotion.reduceMotion(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(reduced, isTrue);
  });

  group('impulseForPeak', () {
    double peakOf(SpringDescription spring, double velocity) {
      final simulation = SpringSimulation(spring, 0, 0, velocity);
      return [for (var ms = 0; ms <= 2000; ms++) simulation.x(ms / 1000)]
          .reduce(math.max);
    }

    for (final (name, spring) in [
      ('springBouncy', AppMotion.springBouncy),
      ('springWobble', AppMotion.springWobble),
      ('springCalm', AppMotion.springCalm),
    ]) {
      test('a $name kicked with it peaks at the asked distance', () {
        final velocity = AppMotion.impulseForPeak(spring, 8);

        expect(velocity, greaterThan(0));
        expect(peakOf(spring, velocity), closeTo(8, 0.01));
      });
    }
  });
}
