import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

void main() {
  late AppDependencies deps;
  var clock = Duration.zero;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() {
    deps = AppDependencies();
    clock = Duration.zero;
  });

  Future<void> frames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Map<String, double> spineXs(WidgetTester tester) => {
    for (final element in find.byType(BookSpine).evaluate())
      if (element.renderObject case final RenderBox box)
        (element.widget as BookSpine).book.id: box
            .localToGlobal(box.size.center(Offset.zero))
            .dx,
  };

  Future<double> shake(
    WidgetTester tester, {
    required double amplitude,
    Duration length = const Duration(milliseconds: 800),
  }) async {
    final rest = spineXs(tester);
    var most = 0.0;
    void measure() {
      for (final MapEntry(key: id, value: x) in spineXs(tester).entries) {
        if (rest[id] case final from?) {
          most = math.max(most, (x - from).abs());
        }
      }
    }

    const step = Duration(milliseconds: 20);
    for (var t = Duration.zero; t < length; t += step) {
      final seconds = t.inMicroseconds / Duration.microsecondsPerSecond;
      deps.shake.send((
        x: amplitude * math.sin(2 * math.pi * 4 * seconds),
        y: 0,
        z: 0,
        at: clock += step,
      ));
      await tester.pump(step);
      if (find.byType(ScatterView).evaluate().isNotEmpty) return most;
      measure();
    }
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      measure();
    }
    clock += AppMotion.shakeCooldown;
    return most;
  }

  bool smashed(WidgetTester tester) {
    final state = pileCubitOf(tester).state;
    return state.smashRequested || state.smashFrom != null;
  }

  testWidgets('a light shake wobbles the pile without smashing it', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(8));
    await tester.pumpAndSettle();
    expect(deps.shake.listeners, 1);

    final moved = await shake(tester, amplitude: 10);

    expect(moved, greaterThan(1));
    expect(smashed(tester), isFalse);
  });

  testWidgets('a harder light shake wobbles the pile further', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(8));
    await tester.pumpAndSettle();
    final gentle = await shake(tester, amplitude: 9);
    await tester.pumpAndSettle();

    final firm = await shake(tester, amplitude: 18);

    expect(firm, greaterThan(gentle));
  });

  testWidgets('a hard shake smashes the pile, like the Smash button', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(8));
    await tester.pumpAndSettle();

    await shake(tester, amplitude: 25);

    expect(smashed(tester), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(ScatterView), findsOneWidget);
  });

  testWidgets('with Shake to smash off, a hard shake only wobbles', (
    tester,
  ) async {
    deps.shake.smashOn = false;
    await pumpPilePage(tester, deps, pile: pileBooks(8));
    await tester.pumpAndSettle();

    final moved = await shake(tester, amplitude: 25);

    expect(smashed(tester), isFalse);
    expect(moved, greaterThan(1));
  });

  testWidgets('turning Shake to smash off takes effect at once', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(8));
    await tester.pumpAndSettle();

    await deps.shake.setSmashOn(on: false);
    await shake(tester, amplitude: 25);

    expect(smashed(tester), isFalse);
  });

  testWidgets('a hard shake while a book is lifted leaves the pile alone', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(8));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(spineOf('b3')));
    await tester.pump(const Duration(milliseconds: 700));

    await shake(tester, amplitude: 25);
    expect(smashed(tester), isFalse);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(smashed(tester), isFalse);
    expect(spineOf('b3'), findsOneWidget);
  });

  testWidgets('reads no sensor under reduce motion', (tester) async {
    await pumpPilePage(
      tester,
      deps,
      pile: pileBooks(8),
      disableAnimations: true,
    );

    expect(deps.shake.listeners, 0);
  });

  testWidgets('still listens in landscape', (tester) async {
    await pumpPilePage(
      tester,
      deps,
      pile: pileBooks(8),
      size: Size(phone.height, phone.width),
    );

    expect(deps.shake.listeners, 1);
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
    expect(deps.shake.listeners, 0);

    [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    expect(deps.shake.listeners, 1);
  });

  testWidgets('stops while a book page covers the pile', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(8));

    await tester.tap(spineOf('b3'));
    await tester.pumpAndSettle();
    expect(find.text('detail b3'), findsOneWidget);
    expect(deps.shake.listeners, 0);

    GoRouter.of(tester.element(find.text('detail b3'))).pop();
    await tester.pumpAndSettle();
    expect(deps.shake.listeners, 1);
  });

  testWidgets('stops while re-arranging', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(4));

    await tester.tap(find.text('Re-arrange'));
    await frames(tester, 30);

    expect(deps.shake.listeners, 0);
  });

  testWidgets('stops once the pile is smashed', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(5));

    await tester.tap(find.text('Smash'));
    await tester.pumpAndSettle();

    expect(deps.shake.listeners, 0);
  });
}
