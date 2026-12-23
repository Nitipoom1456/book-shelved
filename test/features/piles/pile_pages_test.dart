import 'dart:async';
import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/features/paywall/more_piles_dialog.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/pile_tabs.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import '../pile/pile_test_kit.dart';

final Pile _work = Pile(
  id: 'work',
  name: 'Work',
  sortOrder: 1,
  createdAt: DateTime.utc(2026),
);

final Pile _wishlist = Pile(
  id: Pile.defaultWishId,
  name: 'Wishlist',
  sortOrder: 2,
  createdAt: DateTime.utc(2026),
  kind: PileKind.wish,
);

void main() {
  late AppDependencies deps;
  late List<Pile> piles;
  late StreamController<List<Pile>> changes;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(PileKind.dong);
  });

  setUp(() {
    deps = AppDependencies();
    piles = [mainPile, _work];
    changes = StreamController.broadcast();
    when(deps.piles.watchPiles).thenAnswer((_) async* {
      yield piles;
      yield* changes.stream;
    });
  });

  tearDown(() => changes.close());

  PilesCubit pilesOf(WidgetTester tester) =>
      tester.element(find.byType(PileTabs)).read<PilesCubit>();

  int page(WidgetTester tester) =>
      tester.widget<PageView>(find.byType(PageView)).controller!.page!.round();

  Finder tab(String name) =>
      find.descendant(of: find.byType(PileTabs), matching: find.text(name));

  Future<void> drag(
    WidgetTester tester,
    Offset from,
    Offset by, {
    Duration hold = Duration.zero,
  }) async {
    final gesture = await tester.startGesture(from);
    if (hold > Duration.zero) await tester.pump(hold);
    for (var i = 1; i <= 12; i++) {
      await gesture.moveBy(by / 12);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
  }

  testWidgets('on Free the + on the tab row offers Lifetime, and See Lifetime '
      'opens the paywall', (tester) async {
    piles = [mainPile, _wishlist];
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    await tester.tap(find.byTooltip('New pile'));
    await tester.pumpAndSettle();
    expect(find.text('More piles come with Lifetime'), findsOneWidget);

    await tester.tap(find.byKey(MorePilesDialog.seeLifetimeKey));
    await tester.pumpAndSettle();

    expect(find.text('Gong Book Lifetime'), findsOneWidget);
    verifyNever(() => deps.piles.createPile(any(), any()));
  });

  testWidgets('shows one tab per pile, the first one selected', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    expect(tab('Main'), findsOneWidget);
    expect(tab('Work'), findsOneWidget);
    expect(pilesOf(tester).state.current, mainPile);
    expect(page(tester), 0);
  });

  testWidgets('dragging along the tab row turns to the next pile', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    await drag(tester, tester.getCenter(tab('Main')), const Offset(-300, 0));
    await tester.pumpAndSettle();

    expect(page(tester), 1);
    expect(pilesOf(tester).state.currentId, 'work');
  });

  testWidgets('tapping a tab turns to its pile', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    await tester.tap(tab('Work'));
    await tester.pumpAndSettle();

    expect(page(tester), 1);
  });

  testWidgets('tapping the pile on the home screen turns back to Main', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    await tester.tap(tab('Work'));
    await tester.pumpAndSettle();
    expect(page(tester), 1);

    deps.homeWidgets.tap('/book/dune');
    await tester.pumpAndSettle();
    expect(page(tester), 1);

    deps.homeWidgets.tap('/');
    await tester.pumpAndSettle();
    expect(page(tester), 0);
  });

  testWidgets('on the second pile, hold and drag still puts a book on the '
      'desk', (tester) async {
    final library = await pumpPilePage(tester, deps, pile: pileBooks(3));
    await tester.tap(tab('Work'));
    await tester.pumpAndSettle();
    library.emit();
    await tester.pumpAndSettle();
    final spine = find.descendant(
      of: find.byType(PileView),
      matching: spineOf('b0'),
    );

    await drag(
      tester,
      tester.getCenter(spine),
      tester.getCenter(find.byType(Desk)) - tester.getCenter(spine),
      hold: const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();

    verify(() => deps.books.changeStatus('b0', BookStatus.reading)).called(1);
  });

  testWidgets('a wish dragged to the desk asks to buy it first', (
    tester,
  ) async {
    piles = [mainPile, _wishlist];
    final library = await pumpPilePage(
      tester,
      deps,
      pile: [pileBook('w0', status: BookStatus.wish)],
    );
    await tester.tap(tab('Wishlist'));
    await tester.pumpAndSettle();
    library.emit();
    await tester.pumpAndSettle();

    await drag(
      tester,
      tester.getCenter(spineOf('w0')),
      tester.getCenter(find.byType(Desk)) - tester.getCenter(spineOf('w0')),
      hold: const Duration(milliseconds: 500),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Buy it first'), findsOneWidget);
    await tester.pumpAndSettle();
    verifyNever(() => deps.books.changeStatus(any(), any()));
  });

  testWidgets('a wish pile counts the books wanted', (tester) async {
    piles = [mainPile, _wishlist];
    final library = await pumpPilePage(
      tester,
      deps,
      pile: [pileBook('w0', status: BookStatus.wish)],
    );
    await tester.tap(tab('Wishlist'));
    await tester.pumpAndSettle();
    library.emit();
    await tester.pumpAndSettle();

    expect(find.text('1 book wanted'), findsOneWidget);
  });

  testWidgets('a book added to another pile shows that pile', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    pilesOf(tester).arrive(
      Book(
        id: 'new',
        title: 'New',
        authors: const [],
        status: BookStatus.dong,
        pileId: 'work',
        addedAt: DateTime.utc(2026, 12, 16),
      ),
    );
    await tester.pumpAndSettle();

    expect(page(tester), 1);
    expect(pilesOf(tester).state.landing, isNull);
  });

  testWidgets('a wish bought on its detail page sends the view to the pile '
      'it went into', (tester) async {
    piles = [mainPile, _wishlist];
    final library = await pumpPilePage(
      tester,
      deps,
      pile: [pileBook('w0', status: BookStatus.wish)],
    );
    await tester.tap(tab('Wishlist'));
    await tester.pumpAndSettle();
    library.emit();
    await tester.pumpAndSettle();

    await tester.tap(spineOf('w0'));
    await tester.pumpAndSettle();
    final bought = Book(
      id: 'w0',
      title: 'Book w0',
      authors: const ['Someone'],
      status: BookStatus.dong,
      pileId: Pile.defaultId,
      addedAt: DateTime.utc(2026, 12, 10),
    );
    Navigator.of(tester.element(find.text('detail w0'))).pop(bought);
    await tester.pump();

    expect(pilesOf(tester).state.currentId, Pile.defaultId);
    expect(pilesOf(tester).state.landing, bought);
    expect(pilesOf(tester).state.landingBought, isTrue);
    await tester.pumpAndSettle();
    expect(page(tester), 0);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      reduced
          ? 'with reduce motion a bought wish cross-fades from ghost to real'
          : 'a bought wish falls into its pile and turns from ghost to real',
      (tester) async {
        final library = await pumpPilePage(
          tester,
          deps,
          pile: [...pileBooks(3), pileBook('new')],
          disableAnimations: reduced,
        );

        pilesOf(tester).arrive(
          Book(
            id: 'new',
            title: 'Book new',
            authors: const ['Someone'],
            status: BookStatus.dong,
            pileId: 'work',
            addedAt: DateTime.utc(2026, 12, 10),
            pageCount: 300,
          ),
          bought: true,
        );
        for (var frame = 0; frame < 40; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        library.emit();

        final ghosts = <double>[];
        for (var frame = 0; frame < 120; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          final painted = [
            for (final element
                in find
                    .descendant(
                      of: spineOf('new'),
                      matching: find.byType(CustomPaint),
                    )
                    .evaluate())
              ((element.widget as CustomPaint).painter! as BoundSpinePainter)
                  .ghost,
          ];
          if (painted.isNotEmpty) ghosts.add(painted.reduce(math.max));
        }
        await tester.pumpAndSettle();

        expect(page(tester), 1);
        expect(ghosts, contains(greaterThan(0.99)));
        expect(ghosts, contains(inExclusiveRange(0.05, 0.95)));
        expect(ghosts.last, 0);
      },
    );
  }

  testWidgets('when the open pile is deleted, Main shows again', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    await tester.tap(tab('Work'));
    await tester.pumpAndSettle();

    changes.add([mainPile]);
    await tester.pumpAndSettle();

    expect(page(tester), 0);
    expect(tab('Work'), findsNothing);
    expect(pilesOf(tester).state.current, mainPile);
  });
  testWidgets('with many piles the tabs keep their names and the open one '
      'scrolls into view', (tester) async {
    piles = [
      mainPile,
      for (var i = 1; i <= 6; i++)
        Pile(
          id: 'p$i',
          name: 'Pile number $i',
          sortOrder: i,
          createdAt: DateTime.utc(2026),
        ),
    ];
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    final row = tester.getRect(find.byType(PileTabs));

    expect(row.contains(tester.getCenter(tab('Pile number 6'))), isFalse);
    pilesOf(tester).select('p6');
    await tester.pumpAndSettle();

    expect(row.contains(tester.getCenter(tab('Pile number 6'))), isTrue);
    expect(page(tester), 6);
  });
}
