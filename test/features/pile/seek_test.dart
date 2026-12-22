import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/widgets/focus_label.dart';
import 'package:book_shelved/features/pile/widgets/found_ring.dart';
import 'package:book_shelved/features/pile/widgets/pile_header.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

void main() {
  late AppDependencies deps;

  setUpAll(() => registerFallbackValue(BookStatus.dong));

  setUp(() => deps = AppDependencies());

  PilesCubit pilesOf(WidgetTester tester) =>
      tester.element(find.byType(PileTopBar)).read<PilesCubit>();

  Finder ringOn(String id) => find.descendant(
    of: find.ancestor(of: spineOf(id), matching: find.byType(Stack)).first,
    matching: find.byType(FoundRing),
  );

  Future<void> frames(WidgetTester tester, Duration time) async {
    const frame = Duration(milliseconds: 16);
    for (var at = Duration.zero; at < time; at += frame) {
      await tester.pump(frame);
    }
  }

  Future<void> seek(WidgetTester tester, Book book) async {
    pilesOf(tester).seek(book);
    await tester.pump();
    await tester.pump();
    await frames(
      tester,
      AppMotion.landingCamera + const Duration(milliseconds: 100),
    );
  }

  testWidgets('a book deep in the pile comes to the focus line and is ringed', (
    tester,
  ) async {
    final pile = pileBooks(40);
    await pumpPilePage(tester, deps, pile: pile);
    expect(spineOf('b30'), findsNothing);

    await seek(tester, pile[30]);

    expect(ringOn('b30'), findsOneWidget);
    expect(find.byType(FoundRing), findsOneWidget);
    expect(find.byKey(FocusLabel.keyOf(pile[30])), findsOneWidget);
    await frames(tester, AppMotion.foundRing);
    expect(find.byType(FoundRing), findsNothing);
    expect(pilesOf(tester).state.sought, isNull);
  });

  testWidgets('the same book can be found twice', (tester) async {
    final pile = pileBooks(5);
    await pumpPilePage(tester, deps, pile: pile);

    await seek(tester, pile[2]);
    await tester.pumpAndSettle();
    await seek(tester, pile[2]);

    expect(ringOn('b2'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('reduce motion jumps there and the ring stays still', (
    tester,
  ) async {
    final pile = pileBooks(40);
    await pumpPilePage(tester, deps, pile: pile, disableAnimations: true);

    pilesOf(tester).seek(pile[30]);
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(ringOn('b30'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FoundRing),
        matching: find.byType(Opacity),
      ),
      findsNothing,
    );
    await frames(tester, AppMotion.foundRing ~/ 2);
    expect(find.byType(FoundRing), findsOneWidget);
    await frames(tester, AppMotion.foundRing);
    expect(find.byType(FoundRing), findsNothing);
  });

  testWidgets('a book on the floor of a smashed pile is ringed', (
    tester,
  ) async {
    final pile = pileBooks(4);
    await pumpPilePage(
      tester,
      deps,
      pile: pile,
      scatter: [
        for (final (index, book) in pile.indexed)
          ScatterPosition(
            bookId: book.id,
            x: 0.2 + index * 0.2,
            y: 0.9,
            angle: 0,
          ),
      ],
    );

    await seek(tester, pile[3]);

    expect(ringOn('b3'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a book that rolled off a full pile is ringed', (tester) async {
    final pile = pileBooks(52);
    await pumpPilePage(tester, deps, pile: pile);
    final spilled = pileCubitOf(tester).state.spilled.first;

    await seek(tester, spilled);

    expect(ringOn(spilled.id), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a book in another pile turns the page to it first', (
    tester,
  ) async {
    when(deps.piles.watchPiles)
        .thenAnswer((_) => Stream.value([mainPile, wishlistPile]));
    final wish = Book(
      id: 'w',
      title: 'Wanted',
      authors: const [],
      status: BookStatus.wish,
      pileId: Pile.defaultWishId,
      addedAt: DateTime.utc(2026),
    );
    final library = PileLibrary(deps, pile: pileBooks(3));
    addTearDown(library.close);
    when(() => deps.books.watchPile(Pile.defaultWishId))
        .thenAnswer((_) => Stream.value([wish]));
    when(() => deps.piles.watchScatter(Pile.defaultWishId))
        .thenAnswer((_) => Stream.value([]));
    await pumpPilePage(tester, deps, pile: const [], library: library);

    pilesOf(tester).seek(wish);
    await frames(
      tester,
      AppMotion.standard +
          AppMotion.landingCamera +
          const Duration(milliseconds: 100),
    );

    expect(spineOf('w'), findsOneWidget);
    expect(find.byType(FoundRing), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a book on the desk opens its detail', (tester) async {
    final reading = pileBook('r', status: BookStatus.reading);
    final library = PileLibrary(deps, pile: pileBooks(3));
    addTearDown(library.close);
    when(deps.books.watchDesk).thenAnswer((_) => Stream.value([reading]));
    await pumpPilePage(tester, deps, pile: const [], library: library);

    pilesOf(tester).seek(reading);
    await tester.pumpAndSettle();

    expect(find.text('detail r'), findsOneWidget);
    expect(find.byType(PilePage), findsNothing);
  });
}
