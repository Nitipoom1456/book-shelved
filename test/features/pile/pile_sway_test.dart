import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:flutter_test/flutter_test.dart';

const _frame = Duration(milliseconds: 16);

void main() {
  late PileSway sway;

  setUp(() => sway = PileSway(vsync: const TestVSync()));

  tearDown(() => sway.dispose());

  Future<void> settle(WidgetTester tester) async {
    sway.release(0);
    await tester.pumpAndSettle();
  }

  Future<double> peakAfterRelease(WidgetTester tester, double velocity) async {
    sway
      ..grab(row: 0)
      ..release(velocity);
    var peak = 0.0;
    while (sway.isMoving) {
      await tester.pump(_frame);
      peak = math.max(peak, sway.value.abs());
    }
    return peak;
  }

  testWidgets('rests upright', (tester) async {
    expect(sway.value, 0);
    expect(sway.valueFor(0), 0);
    expect(sway.isMoving, isFalse);
  });

  testWidgets('a drag tilts toward the finger', (tester) async {
    sway
      ..grab(row: 0)
      ..drag(AppMotion.wobbleDragDistance);
    await tester.pumpAndSettle();

    expect(sway.value, closeTo(0.76, 0.01));

    sway.drag(-2 * AppMotion.wobbleDragDistance);
    await tester.pumpAndSettle();

    expect(sway.value, closeTo(-0.76, 0.01));
    await settle(tester);
  });

  testWidgets('never tips past full tilt however far you drag', (tester) async {
    sway
      ..grab(row: 0)
      ..drag(100000);
    for (var i = 0; i < 40; i++) {
      await tester.pump(_frame);
      expect(sway.valueFor(0), lessThanOrEqualTo(1));
    }
    await settle(tester);
  });

  testWidgets('springs back to rest, swaying past center on the way', (
    tester,
  ) async {
    sway
      ..grab(row: 0)
      ..drag(AppMotion.wobbleDragDistance);
    await tester.pumpAndSettle();

    sway.release(0);
    var lowest = sway.value;
    while (sway.isMoving) {
      await tester.pump(_frame);
      lowest = math.min(lowest, sway.value);
    }

    expect(lowest, lessThan(-0.1));
    expect(sway.value, closeTo(0, 0.01));
    expect(sway.valueFor(0), sway.valueFor(40));
  });

  testWidgets('a fling swings further than a gentle release', (tester) async {
    final gentle = await peakAfterRelease(tester, 1000);
    final fling = await peakAfterRelease(tester, AppMotion.wobbleFullVelocity);

    expect(fling, greaterThan(gentle));
    expect(fling, lessThanOrEqualTo(1));
  });

  testWidgets('fling speed counts only up to 4000 px/s', (tester) async {
    final full = await peakAfterRelease(tester, AppMotion.wobbleFullVelocity);
    final wild = await peakAfterRelease(
      tester,
      AppMotion.wobbleFullVelocity * 10,
    );

    expect(wild, closeTo(full, 0.001));
  });

  testWidgets('a nudge sways the pile a little and settles back', (
    tester,
  ) async {
    sway.nudge(row: 0, impulse: AppMotion.landingWobbleImpulse);
    var peak = 0.0;
    while (sway.isMoving) {
      await tester.pump(_frame);
      peak = math.max(peak, sway.value.abs());
    }

    expect(peak, greaterThan(0.1));
    expect(peak, lessThan(0.5));
    expect(sway.value, closeTo(0, 0.001));
  });

  testWidgets('a nudge spreads out from the row it hit', (tester) async {
    sway.nudge(row: 10, impulse: AppMotion.landingWobbleImpulse);
    for (var i = 0; i < 4; i++) {
      await tester.pump(_frame);
    }

    expect(sway.valueFor(10), greaterThan(sway.valueFor(14)));
    expect(sway.valueFor(6), sway.valueFor(14));
    await tester.pumpAndSettle();
  });

  testWidgets('neighbors follow the row under the finger a little later', (
    tester,
  ) async {
    sway
      ..grab(row: 10)
      ..drag(AppMotion.wobbleDragDistance);
    for (var i = 0; i < 4; i++) {
      await tester.pump(_frame);
    }

    final grabbed = sway.valueFor(10);
    expect(grabbed, greaterThan(sway.valueFor(13)));
    expect(sway.valueFor(13), greaterThan(sway.valueFor(16)));
    expect(sway.valueFor(7), sway.valueFor(13));
    await settle(tester);
  });

  testWidgets('the lag stops growing after 8 rows', (tester) async {
    sway
      ..grab(row: 0)
      ..drag(AppMotion.wobbleDragDistance);
    for (var i = 0; i < 10; i++) {
      await tester.pump(_frame);
    }

    expect(sway.valueFor(8), sway.valueFor(30));
    expect(sway.valueFor(7), greaterThan(sway.valueFor(8)));
    await settle(tester);
  });

  test('higher spines sway more than lower ones', () {
    expect(PileSway.amplitudeFor(0, 10), 1);
    expect(PileSway.amplitudeFor(9, 10), closeTo(0.37, 1e-9));
    expect(
      PileSway.amplitudeFor(4, 10),
      inExclusiveRange(PileSway.amplitudeFor(9, 10), 1),
    );
    expect(PileSway.amplitudeFor(0, 1), 1);
  });

  testWidgets('adds the tilt on top of the rest pose', (tester) async {
    const rest = SpineRestPose(rotation: 0.01, offsetX: 4);
    expect(sway.poseFor(rest, row: 0, count: 1), rest);

    sway
      ..grab(row: 0)
      ..drag(100000);
    await tester.pumpAndSettle();

    final pose = sway.poseFor(rest, row: 0, count: 1);
    expect(
      pose.rotation,
      closeTo(0.01 + AppMotion.wobbleMaxRotationDegrees * math.pi / 180, 1e-3),
    );
    expect(pose.offsetX, closeTo(4 + AppMotion.wobbleMaxSway, 0.01));
    await settle(tester);
  });
}
