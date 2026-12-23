import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/motion/tilt.dart';
import 'package:book_shelved/features/pile/pile_turn.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/pile/widgets/turned.dart';
import 'package:book_shelved/features/pile/zoom/zoom_box.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

double turnAt(WidgetTester tester, int row) => tester
    .widget<Turned>(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is PileSpine && widget.row == row,
        ),
        matching: find.byType(Turned),
      ),
    )
    .angle;

List<double> allTurns(WidgetTester tester) => [
  for (final turned in tester.widgetList<Turned>(find.byType(Turned)))
    turned.angle,
];

Offset pileCenter(WidgetTester tester) =>
    tester.getCenter(find.byType(PileView));

Future<List<TestGesture>> twoFingerSlide(
  WidgetTester tester,
  double dx, {
  bool release = true,
  void Function()? eachFrame,
}) async {
  final center = pileCenter(tester);
  final top = await tester.startGesture(center - const Offset(0, 60));
  final bottom = await tester.startGesture(center + const Offset(0, 60));
  final steps = math.max(20, (dx.abs() / 6).ceil());
  for (var i = 0; i < steps; i++) {
    await top.moveBy(Offset(dx / steps, 0));
    await bottom.moveBy(Offset(dx / steps, 0));
    await tester.pump(const Duration(milliseconds: 16));
    eachFrame?.call();
  }
  if (!release) return [top, bottom];
  await top.up();
  await bottom.up();
  return const [];
}

void main() {
  late AppDependencies deps;
  const bottomRow = 7;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() => deps = AppDependencies());

  Future<void> frames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('only a near-white book turns with an edge', (tester) async {
    await pumpPilePage(
      tester,
      deps,
      pile: [
        pileBook('white', spineColor: 0xFFFFFFFF),
        pileBook('navy', spineColor: 0xFF3F4A6B),
      ],
    );
    expect([
      for (final turned in tester.widgetList<Turned>(find.byType(Turned)))
        turned.end.edge,
    ], unorderedEquals([isNull, AppColors.light.borderCover]));
  });

  group('two-finger drag', () {
    testWidgets(
      'turns the pile, never past 35°, and springs back to face you',
      (tester) async {
        await pumpPilePage(tester, deps, pile: pileBooks(8));
        expect(allTurns(tester), everyElement(0));

        var most = 0.0;
        await twoFingerSlide(
          tester,
          600,
          release: false,
          eachFrame: () {
            for (final angle in allTurns(tester)) {
              if (angle.abs() > most) most = angle.abs();
            }
          },
        ).then((fingers) async {
          await frames(tester, 30);
          expect(turnAt(tester, bottomRow), greaterThan(0.5));
          for (final finger in fingers) {
            await finger.up();
          }
        });

        expect(most, lessThanOrEqualTo(PileTurn.maxRadians + 1e-9));
        expect(most, greaterThan(PileTurn.maxRadians * 0.9));
        await tester.pumpAndSettle();
        expect(allTurns(tester), everyElement(closeTo(0, 1e-3)));
      },
    );

    testWidgets('a drag the other way turns the other way', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));

      final fingers = await twoFingerSlide(tester, -120, release: false);
      await frames(tester, 30);

      expect(turnAt(tester, bottomRow), lessThan(0));
      for (final finger in fingers) {
        await finger.up();
      }
      await tester.pumpAndSettle();
    });

    testWidgets('upper books trail the lower ones', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));

      final fingers = await twoFingerSlide(tester, 160, release: false);

      expect(turnAt(tester, 0), greaterThanOrEqualTo(0));
      expect(turnAt(tester, 0), lessThan(turnAt(tester, bottomRow)));
      for (final finger in fingers) {
        await finger.up();
      }
      await tester.pumpAndSettle();
    });

    testWidgets('a spread zooms without turning', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));
      final center = pileCenter(tester);
      final top = await tester.startGesture(center - const Offset(0, 40));
      final bottom = await tester.startGesture(center + const Offset(0, 40));
      for (var i = 1; i <= 10; i++) {
        await top.moveTo(center - Offset(4.0 * i, 40.0 + 12 * i));
        await bottom.moveTo(center + Offset(4.0 * i, 40.0 + 12 * i));
        await tester.pump(const Duration(milliseconds: 16));
        expect(allTurns(tester), everyElement(0));
      }

      expect(tester.widget<ZoomBox>(find.byType(ZoomBox)).scale, isNot(1));
      await top.up();
      await bottom.up();
      await tester.pumpAndSettle();
    });

    testWidgets('reduce motion still turns, and comes back without overshoot', (
      tester,
    ) async {
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(8),
        disableAnimations: true,
      );

      await twoFingerSlide(tester, 160);
      final seen = <double>[];
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(turnAt(tester, bottomRow));
      }

      expect(seen.first, greaterThan(0));
      expect(seen, everyElement(greaterThanOrEqualTo(-1e-9)));
      expect(seen.last, closeTo(0, 1e-3));
    });
  });

  group('tilt', () {
    Future<void> tilt(
      WidgetTester tester,
      double rate, {
      int samples = 12,
    }) async {
      for (var i = 0; i < samples; i++) {
        deps.tilt.send((rate: rate, at: Duration(milliseconds: 16 * i)));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await frames(tester, 30);
    }

    testWidgets('tilting the phone turns the pile toward the tilt', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));
      expect(deps.tilt.listeners, 1);

      await tilt(tester, 2);

      final angle = turnAt(tester, bottomRow);
      expect(angle, greaterThan(0.1));
      expect(angle, lessThanOrEqualTo(PileTurn.maxRadians));
    });

    testWidgets('keeps turning while samples come faster than frames', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));
      var at = Duration.zero;
      final seen = <double>[];
      for (var frame = 0; frame < 20; frame++) {
        for (var i = 0; i < 4; i++) {
          deps.tilt.send((rate: 2, at: at));
          at += const Duration(milliseconds: 4);
        }
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(turnAt(tester, bottomRow));
      }

      expect(seen[10], greaterThan(0.05));
      expect(seen.last, greaterThan(seen[10]));
    });

    testWidgets('a release keeps its wobble while the phone is held still', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));
      var at = Duration.zero;
      void still() {
        deps.tilt.send((rate: 0, at: at));
        at += const Duration(milliseconds: 16);
      }

      await twoFingerSlide(tester, 160, eachFrame: still);
      final seen = <double>[];
      for (var i = 0; i < 90; i++) {
        still();
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(turnAt(tester, bottomRow));
      }

      expect(seen.reduce(math.min), lessThan(-0.01));
      expect(seen.last.abs(), lessThan(0.01));
    });

    testWidgets('a still phone does not redraw a pile at rest', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));
      await tester.pumpAndSettle();

      deps.tilt.send((rate: 0, at: Duration.zero));
      deps.tilt.send((rate: 0, at: const Duration(milliseconds: 16)));
      await tester.idle();

      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('reads no sensor in landscape', (tester) async {
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(8),
        size: Size(phone.height, phone.width),
      );

      expect(deps.tilt.listeners, 0);
    });

    testWidgets('reads no sensor under reduce motion', (tester) async {
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(8),
        disableAnimations: true,
      );

      expect(deps.tilt.listeners, 0);
    });

    testWidgets('the Settings switch stops the sensor and lays the pile flat', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));
      await tilt(tester, 2);
      expect(turnAt(tester, bottomRow), greaterThan(0));

      await deps.tilt.setTiltOn(on: false);
      await tester.pumpAndSettle();

      expect(deps.tilt.listeners, 0);
      expect(allTurns(tester), everyElement(closeTo(0, 1e-3)));

      await deps.tilt.setTiltOn(on: true);
      await tester.pump();
      expect(deps.tilt.listeners, 1);
    });

    testWidgets('stops in the background and starts again on return', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));

      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump();
      expect(deps.tilt.listeners, 0);

      [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump();
      expect(deps.tilt.listeners, 1);
    });

    testWidgets('stops while a book page covers the pile', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(8));

      await tester.tap(spineOf('b3'));
      await tester.pumpAndSettle();
      expect(find.text('detail b3'), findsOneWidget);
      expect(deps.tilt.listeners, 0);

      GoRouter.of(tester.element(find.text('detail b3'))).pop();
      await tester.pumpAndSettle();
      expect(deps.tilt.listeners, 1);
    });

    testWidgets('stops while re-arranging', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(4));

      await tester.tap(find.text('Re-arrange'));
      await frames(tester, 30);

      expect(deps.tilt.listeners, 0);
    });

    testWidgets('stops once the pile is smashed', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(5));

      await tester.tap(find.text('Smash'));
      await tester.pumpAndSettle();

      expect(deps.tilt.listeners, 0);
    });
  });

  group('TiltFilter', () {
    TiltSample at(int ms, double rate) =>
        (rate: rate, at: Duration(milliseconds: ms));

    test('adds up the turn rate into an angle', () {
      final filter = TiltFilter()..add(at(0, 1));
      for (var ms = 10; ms <= 100; ms += 10) {
        filter.add(at(ms, 1));
      }

      final angle = filter.value * PileTurn.maxRadians;
      expect(angle, greaterThan(0.08));
      expect(angle, lessThan(0.1));
    });

    test('drifts back to face you while the phone is held still', () {
      final filter = TiltFilter()..add(at(0, 0));
      for (var ms = 10; ms <= 100; ms += 10) {
        filter.add(at(ms, 2));
      }
      final tilted = filter.value;
      for (var ms = 110; ms <= 3000; ms += 10) {
        filter.add(at(ms, 0));
      }

      expect(filter.value, lessThan(tilted * 0.1));
      expect(filter.value, greaterThanOrEqualTo(0));
    });

    test('never turns past 35°', () {
      final filter = TiltFilter()..add(at(0, 0));
      for (var ms = 10; ms <= 1000; ms += 10) {
        filter.add(at(ms, -50));
      }

      expect(filter.value, -1);
    });

    test('comes off the stop as soon as the phone turns back', () {
      final filter = TiltFilter()..add(at(0, 0));
      for (var ms = 10; ms <= 1000; ms += 10) {
        filter.add(at(ms, -50));
      }
      filter
        ..add(at(1010, 5))
        ..add(at(1020, 5));

      expect(filter.value, greaterThan(-1));
    });

    test('skips a gap in the samples instead of jumping', () {
      final filter = TiltFilter()
        ..add(at(0, 0))
        ..add(at(AppMotion.pileTiltMaxGap.inMilliseconds + 1000, 10));

      expect(filter.value, 0);
    });
  });
}
