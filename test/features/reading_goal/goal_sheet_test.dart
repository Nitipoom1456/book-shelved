import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/pile/widgets/height_counter.dart';
import 'package:book_shelved/features/pile/widgets/pile_header.dart';
import 'package:book_shelved/features/reading_goal/goal_sheet.dart';
import 'package:book_shelved/features/reading_goal/widgets/goal_chart.dart';
import 'package:book_shelved/features/reading_goal/widgets/goal_form.dart';
import 'package:book_shelved/features/reading_goal/widgets/goal_ring.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late AppDependencies deps;
  final today = DateTime(2026, 12, 23, 9);

  List<Book> pile(int count) => [
    for (var i = 0; i < count; i++)
      Book(
        id: 'b$i',
        title: 'Book $i',
        authors: const [],
        status: BookStatus.dong,
        pileId: Pile.defaultId,
        addedAt: DateTime.utc(2026),
        spineColor: 0xFF3F4A6B,
      ),
  ];

  ReadingGoal goal({
    int target = 10,
    DateTime? dueOn,
    DateTime? createdAt,
    GoalKind kind = GoalKind.books,
  }) => ReadingGoal(
    id: 'goal',
    plan: GoalPlan(
      kind: kind,
      target: target,
      dueOn: dueOn ?? DateTime(2027, 6),
    ),
    createdAt: createdAt ?? DateTime(2026, 12, 2, 9),
  );

  setUp(() {
    deps = AppDependencies()..goals.now = today;
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    deps.season = WrappedSeason(now: () => today);
    when(deps.piles.watchPiles)
        .thenAnswer((_) => Stream.value([mainPile, wishlistPile]));
  });

  Future<void> openApp(
    WidgetTester tester, {
    int now = 15,
    int start = 20,
    Locale locale = const Locale('en'),
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    tester.platformDispatcher
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      )
      ..textScaleFactorTestValue = textScale
      ..localesTestValue = [locale];
    tester.view
      ..physicalSize = size * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    addTearDown(tester.view.reset);
    when(() => deps.books.watchPile(Pile.defaultId))
        .thenAnswer((_) => Stream.value(pile(now)));
    when(() => deps.books.watchUnread(at: any(named: 'at'))).thenAnswer(
      (call) =>
          Stream.value(pile(call.namedArguments[#at] == null ? now : start)),
    );
    await tester.pumpWidget(
      App(repositories: deps.providers, now: () => today),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byType(GoalRing));
    await tester.pumpAndSettle();
    expect(find.byType(GoalSheet), findsOneWidget);
  }

  Future<void> press(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('sets a goal in books from the empty ring', (tester) async {
    await openApp(tester);
    expect(find.byTooltip('Set a goal for your pile'), findsOneWidget);
    await openSheet(tester);
    expect(find.text('Now 15 books'), findsOneWidget);
    expect(find.text('Mar 23, 2027'), findsOneWidget);

    await tester.enterText(find.byKey(GoalForm.targetKey), '9');
    await tester.pump();
    await press(tester, 'Set this goal');

    expect(
      deps.goals.goal?.plan,
      GoalPlan(kind: GoalKind.books, target: 9, dueOn: DateTime(2027, 3, 23)),
    );
    expect(find.text('6 books to go'), findsOneWidget);
    expect(find.byType(GoalChart), findsOneWidget);
  });

  testWidgets('a goal has to be smaller than the pile', (tester) async {
    await openApp(tester);
    await openSheet(tester);
    for (final wrong in ['15', '200']) {
      await tester.enterText(find.byKey(GoalForm.targetKey), wrong);
      await tester.pump();
      expect(find.text('Pick a number below 15 books.'), findsOneWidget);
      await press(tester, 'Set this goal');
      expect(deps.goals.goal, isNull);
    }
    await tester.enterText(find.byKey(GoalForm.targetKey), '');
    await tester.pumpAndSettle();
    expect(find.textContaining('Pick a number'), findsNothing);
    await press(tester, 'Set this goal');
    expect(deps.goals.goal, isNull);
  });

  testWidgets('a height goal counts in centimeters', (tester) async {
    await openApp(tester);
    await openSheet(tester);
    await press(tester, 'Height');
    await press(tester, 'Set this goal');

    expect(deps.goals.goal?.plan.kind, GoalKind.height);
    expect(find.textContaining(' cm to go'), findsOneWidget);
  });

  testWidgets('changing a goal keeps where it started', (tester) async {
    deps.goals.goal = goal();
    await openApp(tester);
    expect(find.byTooltip('Pile goal, 50%'), findsOneWidget);
    await openSheet(tester);
    expect(find.textContaining('You started at 20 books'), findsOneWidget);
    await press(tester, 'Change goal');
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);
    expect(find.text('Jun 1, 2027'), findsOneWidget);
    await tester.enterText(find.byKey(GoalForm.targetKey), '5');
    await tester.pump();
    await press(tester, 'Set this goal');

    expect(deps.goals.goal?.id, 'goal');
    expect(deps.goals.goal?.createdAt, DateTime(2026, 12, 2, 9));
    expect(find.text('10 books to go'), findsOneWidget);
  });

  testWidgets('a reached goal offers a new one', (tester) async {
    deps.goals.goal = goal();
    await openApp(tester, now: 10);
    expect(find.byTooltip('Pile goal reached'), findsOneWidget);
    await openSheet(tester);
    expect(find.text('You made it'), findsOneWidget);
    await press(tester, 'Set a new goal');
    await press(tester, 'Set this goal');

    expect(deps.goals.goal?.id, isNot('goal'));
    expect(deps.goals.goal?.createdAt, today);
  });

  testWidgets('a passed date is no failure', (tester) async {
    deps.goals.goal = goal(dueOn: DateTime(2026, 12, 20));
    await openApp(tester);
    await openSheet(tester);
    expect(find.text('The date has passed'), findsOneWidget);
    expect(find.textContaining('No hurry'), findsOneWidget);
    await press(tester, 'Pick a new date');
    expect(find.text('Mar 23, 2027'), findsOneWidget);
    await press(tester, 'Set this goal');
    expect(deps.goals.goal?.id, 'goal');
    expect(find.text('5 books to go'), findsOneWidget);
  });

  testWidgets('a pile that grew gets a kind word', (tester) async {
    deps.goals.goal = goal();
    await openApp(tester, now: 24);
    expect(find.byTooltip('Pile goal, 0%'), findsOneWidget);
    await openSheet(tester);
    expect(find.textContaining('Piles do that'), findsOneWidget);
  });

  testWidgets('removes a goal only after asking', (tester) async {
    deps.goals.goal = goal();
    await openApp(tester);
    await openSheet(tester);
    await press(tester, 'Remove goal');
    await press(tester, 'Cancel');
    expect(deps.goals.goal, isNotNull);

    await press(tester, 'Remove goal');
    await tester.tap(find.widgetWithText(FilledButton, 'Remove goal'));
    await tester.pumpAndSettle();
    expect(deps.goals.goal, isNull);
    expect(find.byType(GoalForm), findsOneWidget);
  });

  testWidgets('a save that fails says so and keeps the form', (tester) async {
    await openApp(tester);
    await openSheet(tester);
    deps.goals.error = Exception('disk full');
    await press(tester, 'Set this goal');

    expect(find.text("Couldn't save that. Try again."), findsOneWidget);
    expect(find.byType(GoalForm), findsOneWidget);
  });

  testWidgets('a free user tries it, buys, and the goal is there', (
    tester,
  ) async {
    deps.entitlements.setForDevelopment(Entitlement.free);
    deps.shop.isOpen = true;
    deps.auth
      ..providers = SignInProvider.values.toSet()
      ..user = const Account(id: 'u1', providers: {SignInProvider.apple});
    await openApp(tester);
    await openSheet(tester);
    await press(tester, 'Set this goal with Lifetime');
    expect(find.byType(PaywallPage), findsOneWidget);
    expect(find.text('A goal for your pile'), findsOneWidget);
    expect(deps.goals.goal, isNull);

    await press(tester, 'Get Lifetime · ฿399.00');
    expect(deps.goals.goal, isNotNull);
  });

  testWidgets('leaving the paywall keeps nothing', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.free);
    await openApp(tester);
    await openSheet(tester);
    await press(tester, 'Set this goal with Lifetime');
    GoRouter.of(tester.element(find.byType(PaywallPage))).pop();
    await tester.pumpAndSettle();
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await tester.pumpAndSettle();

    expect(deps.goals.goal, isNull);
  });

  testWidgets('without Lifetime a kept goal shows no progress', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.free);
    deps.goals.goal = goal();
    await openApp(tester);
    expect(find.byTooltip('Set a goal for your pile'), findsOneWidget);
    await openSheet(tester);
    expect(find.byType(GoalChart), findsNothing);
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);
  });

  testWidgets('an empty pile has no ring, and no form', (tester) async {
    await openApp(tester, now: 0);
    expect(find.byTooltip('Set a goal for your pile'), findsNothing);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/goal');
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing is waiting'), findsOneWidget);
    expect(find.byType(GoalForm), findsNothing);
  });

  group('the chart', () {
    setUp(() {
      deps.goals
        ..goal = goal()
        ..snapshots = [
          PileSnapshot(day: DateTime(2026, 12, 5), books: 18, centimeters: 40),
          PileSnapshot(day: DateTime(2026, 12, 12), books: 17, centimeters: 38),
        ];
    });

    testWidgets('starts at today and reads the week under the finger', (
      tester,
    ) async {
      await openApp(tester);
      await openSheet(tester);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('15 books'), findsOneWidget);

      final plot = tester.getRect(find.byKey(GoalChart.plotKey));
      await tester.tapAt(plot.centerLeft + const Offset(2, 0));
      await tester.pump();
      expect(find.text('Dec 2, when you started'), findsOneWidget);
      expect(find.text('20 books'), findsOneWidget);

      final finger = await tester.startGesture(plot.centerLeft);
      await finger.moveBy(const Offset(25, 0));
      await finger.moveBy(const Offset(8, 0));
      await tester.pump();
      expect(find.text('Week to Dec 13'), findsOneWidget);
      expect(find.text('17 books'), findsOneWidget);
      await finger.moveTo(plot.centerRight);
      await tester.pump();
      expect(find.text('Today'), findsOneWidget);
      await finger.up();
    });

    testWidgets('a screen reader hears it and steps through the weeks', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openApp(tester);
      await openSheet(tester);
      final chart = find.semantics.byLabel(RegExp('^The pile, week by week'));
      SemanticsNode node() => chart.evaluate().single;
      expect(node().label, contains('from 20 books on Dec 2 to 15 books'));
      expect(node().label, contains('The goal is 10 books by Jun 1, 2027'));
      expect(node().value, 'Today, 15 books');

      tester.semantics.decrease(chart);
      await tester.pump();
      expect(node().value, 'Week to Dec 20, 17 books');
      tester.semantics.increase(chart);
      await tester.pump();
      expect(node().value, 'Today, 15 books');
      handle.dispose();
    });
  });

  testWidgets('the ring never moves the header', (tester) async {
    double bottom() => tester
        .getBottomLeft(
          find.byWidgetPredicate(
            (widget) => widget is PileCounter && widget.kind == PileKind.dong,
          ),
        )
        .dy;
    await openApp(tester);
    final placeholder = tester.getBottomLeft(
      find.byWidgetPredicate(
        (widget) => widget is PileCounter && widget.kind == null,
      ),
    );
    expect(bottom(), placeholder.dy);
    expect(tester.getSize(find.byType(GoalRing)), const Size.square(44));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('the height stops before the ring at text ${scale}x', (
      tester,
    ) async {
      deps.season = WrappedSeason(now: () => DateTime(2026, 11, 20));
      await openApp(tester, size: const Size(360, 800), textScale: scale);
      final height = find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is PileCounter && widget.kind == PileKind.dong,
        ),
        matching: find.byType(HeightCounter),
      );
      final shown = tester.getRect(height);

      expect(shown.right, lessThan(tester.getRect(find.byType(GoalRing)).left));
      expect(shown.height, lessThanOrEqualTo(tester.getSize(height).height));
    });
  }

  for (final locale in const [Locale('en'), Locale('th')]) {
    for (final stage in GoalStageCase.values) {
      testWidgets('fits a small phone with big text: $locale ${stage.name}', (
        tester,
      ) async {
        deps.goals.goal = switch (stage) {
          GoalStageCase.none => null,
          GoalStageCase.going => goal(kind: GoalKind.height),
          GoalStageCase.past => goal(dueOn: DateTime(2026, 12, 20)),
        };
        deps.season = WrappedSeason(now: () => DateTime(2026, 11, 20));
        await openApp(
          tester,
          locale: locale,
          size: const Size(360, 800),
          textScale: 2,
        );
        await openSheet(tester);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(GoalSheet), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}

enum GoalStageCase { none, going, past }
