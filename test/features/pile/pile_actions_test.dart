import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/features/pile/flight/pile_flight_layer.dart';
import 'package:book_shelved/features/pile/scatter/scatter_view.dart';
import 'package:book_shelved/features/pile/widgets/pile_action_bar.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

List<String> _topFirst(WidgetTester tester, Iterable<String> ids) =>
    [...ids]..sort(
      (a, b) => tester
          .getCenter(spineOf(a))
          .dy
          .compareTo(tester.getCenter(spineOf(b)).dy),
    );

Finder get _flying => find.descendant(
  of: find.byType(PileFlightLayer),
  matching: find.byType(BookSpine),
);

void main() {
  late AppDependencies deps;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() => deps = AppDependencies());

  final ids = [for (final book in pileBooks(5)) book.id];

  Future<PileLibrary> scattered(WidgetTester tester) async {
    final library = await pumpPilePage(tester, deps, pile: pileBooks(5));
    await tester.tap(find.text('Smash'));
    await tester.pumpAndSettle();
    expect(library.scatter, hasLength(5));
    return library;
  }

  group('action bar', () {
    testWidgets('offers Smash, Default, Shuffle and Re-arrange', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(3));

      for (final label in ['Smash', 'Default', 'Shuffle', 'Re-arrange']) {
        expect(find.widgetWithText(TextButton, label), findsOneWidget);
      }
      expect(find.byKey(PileActionBar.collapsedKey), findsNothing);
    });

    testWidgets('folds into one button on a small screen', (tester) async {
      final library = await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(3),
        size: const Size(300, 640),
      );
      expect(find.widgetWithText(TextButton, 'Shuffle'), findsNothing);

      await tester.tap(find.byKey(PileActionBar.collapsedKey));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, 'Shuffle'));
      await tester.pumpAndSettle();

      expect(library.orders, hasLength(1));
    });

    testWidgets('is not shown for an empty pile', (tester) async {
      await pumpPilePage(tester, deps, pile: const []);

      expect(find.byType(PileActionBar), findsNothing);
    });
  });

  group('Shuffle', () {
    testWidgets('every book flies to its new place, and the order is saved', (
      tester,
    ) async {
      final library = await pumpPilePage(tester, deps, pile: pileBooks(5));
      final before = _topFirst(tester, ids);

      await tester.tap(find.text('Shuffle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(_flying, findsWidgets);

      await tester.pumpAndSettle();
      expect(_flying, findsNothing);
      final after = _topFirst(tester, ids);
      expect(after, isNot(before));
      expect(library.orders.single, after);
    });

    testWidgets('gathers a scattered pile into a shuffled one', (tester) async {
      final library = await scattered(tester);

      await tester.tap(find.text('Shuffle'));
      await tester.pumpAndSettle();

      expect(find.byType(ScatterView), findsNothing);
      expect(find.byType(PileView), findsOneWidget);
      expect(library.scatter, isEmpty);
      expect(_topFirst(tester, ids), library.orders.single);
    });
  });

  group('Default', () {
    testWidgets('stacks the books back by dong age', (tester) async {
      final library = await pumpPilePage(
        tester,
        deps,
        pile: [for (final id in ids.reversed) pileBook(id)],
      );

      await tester.tap(find.text('Default'));
      await tester.pumpAndSettle();

      expect(_topFirst(tester, ids), ids);
      verify(() => deps.piles.resetOrder(any())).called(1);
      expect(library.order, ids);
    });

    testWidgets('flies a scattered pile back into a stack', (tester) async {
      final library = await scattered(tester);

      await tester.tap(find.text('Default'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(_flying, findsWidgets);
      await tester.pumpAndSettle();

      expect(find.byType(PileView), findsOneWidget);
      expect(library.scatter, isEmpty);
      expect(_topFirst(tester, ids), ids);
    });
  });

  group('Re-arrange', () {
    testWidgets('drag a book down the pile, and Done saves the order', (
      tester,
    ) async {
      final library = await pumpPilePage(tester, deps, pile: pileBooks(4));
      await tester.tap(find.text('Re-arrange'));
      await _settle(tester);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Drag a book up or down'), findsOneWidget);

      final from = tester.getCenter(spineOf('b0'));
      final gesture = await tester.startGesture(from);
      for (var step = 1; step <= 10; step++) {
        await gesture.moveTo(from + Offset(0, step * 9.0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await _settle(tester);
      expect(library.orders, isEmpty);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      final order = _topFirst(tester, ['b0', 'b1', 'b2', 'b3']);
      expect(order.first, isNot('b0'));
      expect(library.orders.single, order);
      expect(find.text('Re-arrange'), findsOneWidget);
    });

    testWidgets('a screen reader can move a book down', (tester) async {
      final library = await pumpPilePage(tester, deps, pile: pileBooks(3));
      await tester.tap(find.text('Re-arrange'));
      await _settle(tester);

      final semantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: spineOf('b0'),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics &&
                    (widget.properties.customSemanticsActions?.isNotEmpty ??
                        false),
              ),
            )
            .first,
      );
      final actions = semantics.properties.customSemanticsActions!;
      expect(actions.keys.map((action) => action.label), ['Move down']);
      actions.values.single();
      await _settle(tester);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(library.orders.single, ['b1', 'b0', 'b2']);
    });

    testWidgets('a tap does not open a book while re-arranging', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(3));
      await tester.tap(find.text('Re-arrange'));
      await _settle(tester);

      await tester.tap(spineOf('b1'));
      await _settle(tester);

      expect(find.text('detail b1'), findsNothing);
    });

    testWidgets('from a scatter, tapped books go back onto the pile '
        'and the rest stay on the floor, also after a restart', (tester) async {
      final library = await scattered(tester);
      await tester.tap(find.text('Re-arrange'));
      await _settle(tester);
      expect(
        find.text('Tap a book on the floor to put it back'),
        findsOneWidget,
      );

      final first = onTop(tester, pileBooks(5));
      await tester.tap(spineOf(first));
      await _settle(tester);
      expect(find.byType(PileView), findsOneWidget);
      final floor = pileBooks(5).where((book) => book.id != first);
      final second = onTop(tester, floor);
      await tester.tap(spineOf(second));
      await _settle(tester);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(library.orders.single.take(2), [second, first]);
      expect(
        library.scatter.map((position) => position.bookId),
        unorderedEquals(ids.where((id) => id != first && id != second)),
      );

      await tester.pumpWidget(const SizedBox());
      await pumpPilePage(tester, deps, pile: const [], library: library);

      expect(find.byType(PileView), findsOneWidget);
      expect(_topFirst(tester, [first, second]), [second, first]);
      for (final position in library.scatter) {
        expect(spineOf(position.bookId), findsOneWidget);
      }
    });
  });

  group('reduce motion', () {
    testWidgets('Shuffle cross-fades to the new order instead of flying', (
      tester,
    ) async {
      final library = await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(5),
        disableAnimations: true,
      );

      await tester.tap(find.text('Shuffle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_flying, findsNothing);
      expect(find.byType(PileView), findsNWidgets(2));

      await tester.pumpAndSettle();
      expect(find.byType(PileView), findsOneWidget);
      expect(_topFirst(tester, ids), library.orders.single);
    });
  });
}
