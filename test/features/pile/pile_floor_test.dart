import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

const _impacts = {
  'HapticFeedbackType.lightImpact',
  'HapticFeedbackType.mediumImpact',
  'HapticFeedbackType.heavyImpact',
};

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: find.byKey(PileView.scrollKey),
        matching: find.byType(Scrollable),
      ),
    )
    .position;

double _buttonTop(WidgetTester tester) => tester
    .getRect(
      find
          .descendant(
            of: find.byType(FilledButton),
            matching: find.byType(Material),
          )
          .first,
    )
    .top;

double _floorBottom(WidgetTester tester) =>
    tester.getRect(find.byKey(PileView.floorKey)).bottom;

bool _squashed(WidgetTester tester) =>
    tester
        .widget<Transform>(
          find
              .ancestor(
                of: find.byKey(PileView.scrollKey),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .entry(1, 1) <
    1;

Future<({bool squashed, double upper, double lower})> _watch(
  WidgetTester tester,
) async {
  final seen = <String, List<double>>{'b20': [], 'b29': []};
  void record() {
    for (final MapEntry(key: id, value: xs) in seen.entries) {
      if (spineOf(id).evaluate().isNotEmpty) {
        xs.add(tester.getCenter(spineOf(id)).dx);
      }
    }
  }

  var squashed = false;
  for (var i = 0; i < 90; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    squashed |= _squashed(tester);
    record();
  }
  await _settle(tester);
  double sway(String id) {
    if (spineOf(id).evaluate().isEmpty) return 0;
    final rest = tester.getCenter(spineOf(id)).dx;
    return seen[id]!.fold(0, (most, x) => math.max(most, (x - rest).abs()));
  }

  return (squashed: squashed, upper: sway('b20'), lower: sway('b29'));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 120; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  late AppDependencies deps;
  late List<Object?> haptics;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() {
    deps = AppDependencies();
    haptics = [];
  });

  int impacts() => haptics.where(_impacts.contains).length;

  group('the floor', () {
    final screens = {
      'a small phone': (size: const Size(375, 667), bottom: 0.0),
      'a phone with a home indicator': (size: phone, bottom: 34.0),
      'an Android phone with gesture navigation': (
        size: const Size(412, 915),
        bottom: 24.0,
      ),
    };
    for (final MapEntry(key: name, value: screen) in screens.entries) {
      Future<void> pump(WidgetTester tester, int books) async {
        tester.view
          ..viewPadding = FakeViewPadding(bottom: screen.bottom * 3)
          ..padding = FakeViewPadding(bottom: screen.bottom * 3);
        addTearDown(tester.view.reset);
        await pumpPilePage(
          tester,
          deps,
          pile: pileBooks(books),
          size: screen.size,
        );
      }

      testWidgets('a short pile rests 16 px above the add button on $name', (
        tester,
      ) async {
        await pump(tester, 2);

        expect(
          _buttonTop(tester) - _floorBottom(tester),
          moreOrLessEquals(16, epsilon: 0.01),
        );
      });

      testWidgets('a tall pile lands 16 px above the add button on $name', (
        tester,
      ) async {
        await pump(tester, 40);
        await tester.fling(
          find.byKey(PileView.scrollKey),
          const Offset(0, -300),
          6000,
        );
        await _settle(tester);

        expect(
          _buttonTop(tester) - _floorBottom(tester),
          moreOrLessEquals(16, epsilon: 0.01),
        );
      });
    }
  });

  group('a fast scroll onto the floor', () {
    testWidgets('shakes the pile once, upper books more', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(30), haptics: haptics);
      await tester.fling(
        find.byKey(PileView.scrollKey),
        const Offset(0, -200),
        6000,
      );
      final shake = await _watch(tester);

      expect(impacts(), 1);
      expect(shake.squashed, isTrue);
      expect(shake.upper, greaterThan(1));
      expect(shake.upper, greaterThan(shake.lower));
    }, variant: TargetPlatformVariant.mobile());

    testWidgets('stops the pile on the floor', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(30));
      final position = _position(tester);
      await tester.fling(
        find.byKey(PileView.scrollKey),
        const Offset(0, -200),
        6000,
      );
      await _settle(tester);

      expect(
        _buttonTop(tester) - _floorBottom(tester),
        moreOrLessEquals(16, epsilon: 0.01),
      );
      expect(position.pixels, lessThan(position.maxScrollExtent));
    }, variant: TargetPlatformVariant.mobile());

    testWidgets('only rings the haptic with reduce motion', (tester) async {
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(30),
        haptics: haptics,
        disableAnimations: true,
      );
      await tester.fling(
        find.byKey(PileView.scrollKey),
        const Offset(0, -200),
        6000,
      );
      final shake = await _watch(tester);

      expect(impacts(), 1);
      expect(shake.squashed, isFalse);
      expect(shake.upper, 0);
      expect(shake.lower, 0);
    });
  });

  testWidgets('a slow arrival on the floor stays calm', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(30), haptics: haptics);
    await tester.fling(
      find.byKey(PileView.scrollKey),
      const Offset(0, -200),
      6000,
    );
    await _settle(tester);
    final position = _position(tester);
    final floor = position.pixels;
    position.jumpTo(floor - 160);
    await tester.pump();
    haptics.clear();
    await tester.fling(
      find.byKey(PileView.scrollKey),
      const Offset(0, -100),
      800,
    );
    final shake = await _watch(tester);

    expect(position.pixels, floor);
    expect(impacts(), 0);
    expect(shake.squashed, isFalse);
  });

  testWidgets('a fast scroll up to the top does not shake', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(30), haptics: haptics);
    final position = _position(tester);
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    await tester.fling(
      find.byKey(PileView.scrollKey),
      const Offset(0, 200),
      6000,
    );
    final shake = await _watch(tester);

    expect(impacts(), 0);
    expect(shake.squashed, isFalse);
  }, variant: TargetPlatformVariant.mobile());

  testWidgets('past the floor the line moves down to the bottom book', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(30));
    final position = _position(tester);
    position.jumpTo(position.maxScrollExtent);
    await _settle(tester);

    expect(
      _buttonTop(tester) - _floorBottom(tester),
      moreOrLessEquals(16, epsilon: 0.01),
    );
    expect(find.text('Book b29'), findsOneWidget);
  });

  testWidgets('a short pile stays on the floor while the line moves', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(4));
    final position = _position(tester);

    expect(find.text('Book b0'), findsOneWidget);

    position.jumpTo(position.maxScrollExtent);
    await _settle(tester);

    expect(
      _buttonTop(tester) - _floorBottom(tester),
      moreOrLessEquals(16, epsilon: 0.01),
    );
    expect(find.text('Book b3'), findsOneWidget);
  });
}
