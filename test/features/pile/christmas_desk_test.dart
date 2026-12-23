import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_santa.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_snow_cap.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/height_counter.dart';
import 'package:book_shelved/features/pile/widgets/pile_header.dart';
import 'package:book_shelved/features/reading_goal/widgets/goal_ring.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

void main() {
  late AppDependencies deps;

  setUpAll(() async {
    registerFallbackValue(BookStatus.dong);
    for (final family in ['Fraunces', 'Anuphan']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
    }
  });

  setUp(() => deps = AppDependencies());

  final christmas = AppTheme.christmas.data(Brightness.dark);
  final santa = find.byType(ChristmasSanta);
  const hatRight = 77.5;

  Future<void> frames(WidgetTester tester, [int count = 30]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<List<Object?>> pumpChristmasDesk(WidgetTester tester) async {
    final haptics = <Object?>[];
    await pumpPilePage(
      tester,
      deps,
      pile: pileBooks(6),
      theme: christmas,
      haptics: haptics,
      disableAnimations: true,
    );
    await deps.books.changeStatus('b0', BookStatus.reading);
    await frames(tester);
    return haptics;
  }

  group('Santa on the desk', () {
    testWidgets('only climbs onto the desk at Christmas', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(3));
      expect(santa, findsNothing);
    });

    testWidgets('sits on the top edge of the desk card', (tester) async {
      await pumpChristmasDesk(tester);
      final card = tester.getRect(find.byType(Desk));
      final rect = tester.getRect(santa);

      expect(rect.top, moreOrLessEquals(card.top - ChristmasSanta.edge));
      expect(rect.right, lessThan(card.right));
      expect(rect.left, greaterThan(card.left));
    });

    testWidgets('never covers the desk counter', (tester) async {
      await pumpChristmasDesk(tester);
      final counter = tester.getRect(find.text('1 of 3'));

      expect(tester.getRect(santa).overlaps(counter), isFalse);
    });

    for (final width in [320.0, 360.0]) {
      testWidgets(
        'stays clear of a tall pile height at ${width.toInt()} wide',
        (tester) async {
          await pumpPilePage(
            tester,
            deps,
            pile: pileBooks(50),
            theme: christmas,
            disableAnimations: true,
            size: Size(width, 700),
          );
          final header = find.descendant(
            of: find.byWidgetPredicate(
              (widget) => widget is PileCounter && widget.kind != null,
            ),
            matching: find.byType(Text),
          );
          final rect = tester.getRect(santa);

          final height = find.descendant(
            of: find.byType(PileCounter),
            matching: find.byType(HeightCounter),
          );
          expect(tester.getRect(height).size, tester.getSize(height));
          expect(header, findsWidgets);
          for (final text in header.evaluate()) {
            expect(
              tester
                  .getRect(find.byElementPredicate((e) => e == text))
                  .overlaps(rect),
              isFalse,
              reason: (text.widget as Text).data,
            );
          }
        },
      );
    }

    for (final width in [320.0, 360.0, 393.0]) {
      testWidgets('keeps his hat off the goal ring at ${width.toInt()} wide', (
        tester,
      ) async {
        when(deps.books.watchUnread)
            .thenAnswer((_) => Stream.value(pileBooks(50)));
        await pumpPilePage(
          tester,
          deps,
          pile: pileBooks(50),
          theme: christmas,
          disableAnimations: true,
          size: Size(width, 700),
        );
        final ring = tester.getRect(find.byType(GoalRing));

        expect(ring.size, const Size.square(44));
        expect(
          tester.getRect(santa).left + hatRight,
          lessThanOrEqualTo(ring.left),
        );
      });
    }

    for (final locale in const [Locale('en'), Locale('th')]) {
      testWidgets('leaves the finished shelf link to taps: $locale', (
        tester,
      ) async {
        when(deps.books.watchShelf).thenAnswer(
          (_) => Stream.value([
            for (var i = 0; i < 12; i++)
              pileBook('f$i', status: BookStatus.finished),
          ]),
        );
        await pumpPilePage(
          tester,
          deps,
          pile: pileBooks(50),
          theme: christmas,
          disableAnimations: true,
          size: const Size(360, 700),
          locale: locale,
        );
        final head = ChristmasSanta.headTarget.shift(tester.getTopLeft(santa));

        expect(
          tester.getRect(find.textContaining('›')).overlaps(head),
          isFalse,
        );
      });
    }

    testWidgets('waves back when his head is tapped', (tester) async {
      final haptics = await pumpChristmasDesk(tester);
      final head = ChristmasSanta.headTarget.shift(tester.getTopLeft(santa));

      haptics.clear();
      await tester.tapAt(head.topLeft + const Offset(6, 6));
      await tester.pump();

      expect(haptics, isNotEmpty);
      expect(find.bySemanticsLabel('Santa'), findsOneWidget);
    });

    testWidgets('lets taps beside his head through to the desk', (
      tester,
    ) async {
      await pumpChristmasDesk(tester);
      final mitten = tester.getBottomLeft(santa) + const Offset(4, -2);
      final desk = tester.renderObject(
        find.descendant(
          of: find.byType(Desk),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final path = tester.hitTestOnBinding(mitten).path;

      expect(path.any((entry) => entry.target == desk), isTrue);
      expect(
        path.any((entry) => entry.target == tester.renderObject(santa)),
        isFalse,
      );
    });
  });

  testWidgets('snow lies on the desk at Christmas', (tester) async {
    await pumpChristmasDesk(tester);
    final cap = tester.getRect(find.byType(ChristmasSnowCap));
    final card = tester.getRect(find.byType(Desk));

    expect(cap.bottom, moreOrLessEquals(card.top));
  });

  group('ChristmasSnowCap.heightAt', () {
    test('grows slowly, then stays at its full height', () {
      expect(ChristmasSnowCap.heightAt(0, calm: false), 0);
      final half = ChristmasSnowCap.heightAt(
        ChristmasSnowCap.growSeconds / 2,
        calm: false,
      );
      expect(half, inExclusiveRange(0, ChristmasSnowCap.maxHeight));
      expect(
        ChristmasSnowCap.heightAt(ChristmasSnowCap.growSeconds, calm: false),
        ChristmasSnowCap.maxHeight,
      );
      expect(
        ChristmasSnowCap.heightAt(600, calm: false),
        ChristmasSnowCap.maxHeight,
      );
    });

    test('is already full when calm', () {
      expect(
        ChristmasSnowCap.heightAt(0, calm: true),
        ChristmasSnowCap.maxHeight,
      );
    });
  });

  group('ChristmasSanta.liftAt', () {
    test('rests most of the loop, then pulls up and settles back', () {
      const loop = ChristmasSanta.loopSeconds;
      expect(ChristmasSanta.liftAt(0), 0);
      expect(ChristmasSanta.liftAt(loop * 0.5), 0);
      expect(
        ChristmasSanta.liftAt(loop * 0.8),
        moreOrLessEquals(ChristmasSanta.pullUp),
      );
      expect(ChristmasSanta.liftAt(loop * 0.999), lessThan(0.1));
      expect(
        ChristmasSanta.liftAt(loop * 1.8),
        ChristmasSanta.liftAt(loop * 0.8),
      );
    });

    test('never lifts higher than the pull-up', () {
      for (var t = 0.0; t < ChristmasSanta.loopSeconds; t += 0.01) {
        expect(
          ChristmasSanta.liftAt(t),
          inInclusiveRange(0, ChristmasSanta.pullUp),
        );
      }
    });
  });
}
