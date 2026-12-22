import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/features/monthly_summary/monthly_summary_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'monthly_stats_test.dart' show book;

void main() {
  late AppDependencies deps;

  setUp(() => deps = AppDependencies());

  Future<void> open(WidgetTester tester, String route) async {
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();
    deps.notifications.tapped.add(route);
    await tester.pumpAndSettle();
  }

  void library(List<Book> books) =>
      when(() => deps.books.booksWithStatus(any()))
          .thenAnswer((_) async => books);

  testWidgets('a tapped monthly notification opens that month', (tester) async {
    library([
      book(added: DateTime(2026, 3, 2), pages: 450),
      book(
        added: DateTime(2026, 3, 2),
        status: BookStatus.finished,
        started: DateTime(2026, 11, 2),
        finished: DateTime(2026, 11, 20),
        pages: 450,
      ),
      book(added: DateTime(2026, 11, 12), pages: 450),
      book(added: DateTime(2026, 11, 14), pages: 450),
    ]);

    await open(tester, '/month/2026-11');

    expect(find.byType(MonthlySummarySheet), findsOneWidget);
    expect(find.text('Your pile in November'), findsOneWidget);
    expect(
      find.text('2 new books joined, 1 finished. Good taste, busy month.'),
      findsOneWidget,
    );
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('6 cm → 9 cm'), findsOneWidget);
    expect(find.text('3 cm taller'), findsOneWidget);
  });

  testWidgets('a pile that got shorter', (tester) async {
    library([
      book(
        added: DateTime(2026, 3, 2),
        status: BookStatus.finished,
        started: DateTime(2026, 11, 2),
        finished: DateTime(2026, 11, 20),
        pages: 450,
      ),
    ]);

    await open(tester, '/month/2026-11');

    expect(find.text('3 cm shorter'), findsOneWidget);
    expect(find.text('3 cm → 0 cm'), findsOneWidget);
  });

  testWidgets('a quiet month says so kindly', (tester) async {
    library([book(added: DateTime(2026, 3, 2), pages: 450)]);

    await open(tester, '/month/2026-11');

    expect(find.text('A quiet month. The pile rested too.'), findsOneWidget);
    expect(find.text('Same height as the month began'), findsOneWidget);
  });

  testWidgets('reduce motion draws the bar at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await open(tester, '/month/2026-11');

    final bar = tester.widget<TweenAnimationBuilder<double>>(
      find.descendant(
        of: find.byType(MonthlySummarySheet),
        matching: find.byType(TweenAnimationBuilder<double>),
      ),
    );
    expect(bar.duration, Duration.zero);
    expect(bar.tween.begin, 1);
  });

  for (final (name, size, scale) in [
    ('landscape', const Size(844, 390), 1.0),
    ('large text', const Size(390, 844), 2.0),
  ]) {
    testWidgets('fits in $name', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final books = [book(added: DateTime(2026, 11, 3), pages: 450)];
      library(books);
      when(() => deps.books.watchPile(any()))
          .thenAnswer((_) => Stream.value(books));

      await open(tester, '/month/2026-11');

      expect(tester.takeException(), isNull);
      expect(find.text('Your pile in November'), findsOneWidget);
    });
  }

  testWidgets('a month the app cannot read', (tester) async {
    await open(tester, '/month/november');

    expect(find.text("Couldn't load this month."), findsOneWidget);
  });

  testWidgets('swiping the sheet down goes back to the pile', (tester) async {
    await open(tester, '/month/2026-11');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(MonthlySummarySheet), findsNothing);
  });
}
