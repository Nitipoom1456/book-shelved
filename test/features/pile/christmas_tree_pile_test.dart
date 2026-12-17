import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_tree.dart';
import 'package:book_shelved/features/pile/widgets/pile_action_bar.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/pile_tabs.dart';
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

  final christmas = AppTheme.christmas.data(Brightness.dark);
  final rows = find.byType(ChristmasTreeRow);

  Future<void> frames(WidgetTester tester, [int count = 60]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> toFloor(WidgetTester tester) async {
    final position = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(PileView.scrollKey),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    position.jumpTo(position.maxScrollExtent);
    await frames(tester, 10);
  }

  List<ChristmasTreeRow> dressed(WidgetTester tester) =>
      tester.widgetList<ChristmasTreeRow>(rows).toList();

  Object? topOf(WidgetTester tester) =>
      dressed(tester).singleWhere((row) => row.row == 0).top;

  Future<PileLibrary> pumpChristmas(
    WidgetTester tester, {
    required List<Book> pile,
  }) => pumpPilePage(
    tester,
    deps,
    pile: pile,
    theme: christmas,
    disableAnimations: true,
  );

  testWidgets('every book in the pile is dressed, the star on the top one', (
    tester,
  ) async {
    await pumpChristmas(tester, pile: pileBooks(5));

    expect(
      dressed(tester).map((row) => row.bookId),
      unorderedEquals(['b0', 'b1', 'b2', 'b3', 'b4']),
    );
    expect(dressed(tester).where((row) => row.top != null), hasLength(1));
    expect(topOf(tester), isNotNull);
    expect(find.byType(ChristmasGifts), findsOneWidget);
  });

  testWidgets('a tall pile leaves room for the star under the actions', (
    tester,
  ) async {
    await pumpChristmas(tester, pile: pileBooks(30));
    final top = find.byWidgetPredicate(
      (widget) => widget is ChristmasTreeRow && widget.row == 0,
    );
    final actions = tester.getRect(find.byType(PileActionBar));
    const tilt = 3.0;

    expect(
      tester.getRect(top).top - actions.bottom,
      greaterThanOrEqualTo(ChristmasTreeRow.headroom - tilt),
    );
  });

  testWidgets('a Paper pile is left plain', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(5));

    expect(rows, findsNothing);
    expect(find.byType(ChristmasGifts), findsNothing);
  });

  testWidgets('a dressed book still opens on tap', (tester) async {
    await pumpChristmas(tester, pile: pileBooks(3));
    final top = dressed(tester).singleWhere((row) => row.row == 0).bookId;

    await tester.tap(spineOf(top), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('detail $top'), findsOneWidget);
  });

  testWidgets('the top cap starts over when a book leaves mid-pile', (
    tester,
  ) async {
    await pumpChristmas(tester, pile: pileBooks(5));
    final before = topOf(tester);

    await deps.books.changeStatus('b2', BookStatus.reading);
    await frames(tester);

    expect(dressed(tester).singleWhere((row) => row.row == 0).bookId, 'b0');
    expect(topOf(tester), isNot(before));
  });

  testWidgets('the gifts make way for books lying on the floor', (
    tester,
  ) async {
    final library = await pumpChristmas(
      tester,
      pile: [
        for (var i = 49; i >= 0; i--)
          pileBook(
            'b$i',
            addedAt: DateTime.utc(2026, 12).add(Duration(hours: i)),
          ),
      ],
    );
    await toFloor(tester);
    expect(find.byType(ChristmasGifts), findsOneWidget);

    final book = pileBook(
      'b50',
      addedAt: DateTime.utc(2026, 12).add(const Duration(hours: 50)),
    );
    tester.element(find.byType(PileTabs)).read<PilesCubit>().arrive(book);
    library.add(book);
    await frames(tester, 600);
    await toFloor(tester);

    final floor = find.byKey(const ValueKey('floor/b50'));
    expect(floor, findsOneWidget);
    expect(find.byType(ChristmasGifts), findsNothing);
    expect(find.descendant(of: floor, matching: rows), findsNothing);
  });

  group('an empty pile', () {
    testWidgets('waits for its star in the snow at Christmas', (tester) async {
      await pumpChristmas(tester, pile: const []);

      expect(find.byType(ChristmasEmptyPile), findsOneWidget);
      expect(
        find.text('Pile up your first book and the star goes on top.'),
        findsOneWidget,
      );
      expect(find.text("Or you just haven't added them yet."), findsNothing);
    });

    testWidgets('keeps its plain words in Paper', (tester) async {
      await pumpPilePage(tester, deps, pile: const []);

      expect(find.byType(ChristmasEmptyPile), findsNothing);
      expect(find.text("Or you just haven't added them yet."), findsOneWidget);
    });
  });
}
