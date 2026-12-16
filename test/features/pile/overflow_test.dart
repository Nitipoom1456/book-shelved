import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/pile/widgets/overflow_card.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/pile_tabs.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

Book _arrival(int i) =>
    pileBook('b$i', addedAt: DateTime.utc(2026, 12).add(Duration(hours: i)));

List<Book> _pile(int count) => [
  for (var i = count - 1; i >= 0; i--) _arrival(i),
];

Finder _onFloor(String id) => find.byKey(ValueKey('floor/$id'));

final Finder _card = find.text('Your pile is taller than the app allows 😅');

void main() {
  late AppDependencies deps;

  setUpAll(() => registerFallbackValue(BookStatus.dong));

  setUp(() => deps = AppDependencies());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> untilOnFloor(WidgetTester tester, String id) async {
    for (var i = 0; i < 600 && _onFloor(id).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
  }

  testWidgets('book 51 lands on a full free pile, then lies on the floor', (
    tester,
  ) async {
    final library = await pumpPilePage(tester, deps, pile: _pile(50));
    expect(_onFloor('b49'), findsNothing);

    final book = _arrival(50);
    tester.element(find.byType(PileTabs)).read<PilesCubit>().arrive(book);
    library.add(book);
    await tester.pump();
    await tester.pump();
    expect(pileCubitOf(tester).state.stack.first.id, 'b50');
    expect(_onFloor('b50'), findsNothing);
    expect(_card, findsNothing);

    await untilOnFloor(tester, 'b50');

    expect(_onFloor('b50'), findsOneWidget);
    expect(pileCubitOf(tester).state.overflow, {'b50'});
    expect(pileCubitOf(tester).state.pile, hasLength(51));
    expect(_card, findsOneWidget);
  });

  testWidgets('with reduce motion the new book goes to the floor too', (
    tester,
  ) async {
    final library = await pumpPilePage(
      tester,
      deps,
      pile: _pile(50),
      disableAnimations: true,
    );

    final book = _arrival(50);
    tester.element(find.byType(PileTabs)).read<PilesCubit>().arrive(book);
    library.add(book);
    await settle(tester);

    expect(_onFloor('b50'), findsOneWidget);
  });

  testWidgets('turning on Lifetime brings the floor books back onto the pile', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: _pile(52));
    expect(_onFloor('b50'), findsOneWidget);
    expect(_onFloor('b51'), findsOneWidget);

    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await settle(tester);

    expect(_onFloor('b50'), findsNothing);
    expect(_onFloor('b51'), findsNothing);
    expect(pileCubitOf(tester).state.stack, hasLength(52));
    expect(_card, findsNothing);

    deps.entitlements.setForDevelopment(Entitlement.free);
    await settle(tester);

    expect(_onFloor('b51'), findsOneWidget);
  });

  testWidgets('the card says what a free pile holds and opens the paywall', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: _pile(51));

    expect(_card, findsOneWidget);
    expect(find.textContaining('A free pile holds 50 books'), findsOneWidget);

    await tester.tap(find.byKey(OverflowCard.seeLifetimeKey));
    await tester.pumpAndSettle();

    expect(find.text('Gong Book Lifetime'), findsOneWidget);
  });

  testWidgets('the card closes and stays closed', (tester) async {
    await pumpPilePage(tester, deps, pile: _pile(51));

    await tester.tap(find.byTooltip('Close'));
    await settle(tester);

    expect(_card, findsNothing);
    expect(_onFloor('b50'), findsOneWidget);
  });

  testWidgets('a book on the floor still opens its detail page', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: _pile(51));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(PileView.scrollKey), const Offset(0, -20000));
    await tester.pumpAndSettle();

    await tester.tapAt(tester.getCenter(_onFloor('b50')).translate(0, -60));
    await tester.pumpAndSettle();

    expect(find.text('detail b50'), findsOneWidget);
  });
}
