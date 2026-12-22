import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_swipe.dart';
import 'package:book_shelved/features/shelf/shelf_cubit.dart';
import 'package:book_shelved/features/shelf/widgets/shelf_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _phone = Size(393, 852);

Book _book(
  String id, {
  BookStatus status = BookStatus.finished,
  DateTime? finishedAt,
  int pages = 320,
}) => Book(
  id: id,
  title: 'Book $id',
  authors: const ['Someone'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime(2024, 3),
  finishedAt: finishedAt ?? DateTime(2026, 5),
  pageCount: pages,
);

void main() {
  late AppDependencies deps;
  late StreamController<List<Book>> shelf;
  late PageController pages;
  late PileSwipe swipe;
  late int toPile;

  setUp(() {
    deps = AppDependencies();
    shelf = StreamController<List<Book>>();
    when(deps.books.watchShelf).thenAnswer((_) => shelf.stream);
    pages = PageController();
    swipe = PileSwipe(pages: pages);
    toPile = 0;
  });

  tearDown(() async {
    pages.dispose();
    await shelf.close();
  });

  Future<void> pumpShelf(WidgetTester tester, List<Book> books) async {
    tester.view
      ..physicalSize = _phone * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: SafeArea(child: ShelfView(onToPile: () => toPile++)),
          ),
          routes: [
            GoRoute(
              path: 'book/:id',
              builder: (context, state) =>
                  Text('detail ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: BlocProvider(
          create: (context) => ShelfCubit(books: context.read()),
          child: PileSwipeScope(
            swipe: swipe,
            child: MaterialApp.router(
              routerConfig: router,
              theme: AppTheme.light(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        ),
      ),
    );
    shelf.add(books);
    await tester.pumpAndSettle();
  }

  testWidgets('an empty shelf says so and leads back to the pile', (
    tester,
  ) async {
    await pumpShelf(tester, const []);

    expect(find.text('Nothing finished yet'), findsOneWidget);
    expect(
      find.text('The shelf is waiting for its first book.'),
      findsOneWidget,
    );
    expect(find.byType(ShelfRowView), findsNothing);

    await tester.tap(find.text('Go to the pile'));
    expect(toPile, 1);
  });

  testWidgets('one finished book stands on this year’s row', (tester) async {
    await pumpShelf(tester, [_book('dune')]);

    expect(find.text('1 finished'), findsNWidgets(2));
    expect(find.text('Since 2026'), findsOneWidget);
    expect(find.byType(ShelfRowView), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Book dune')), findsOneWidget);
  });

  testWidgets('tapping a book opens its detail', (tester) async {
    await pumpShelf(tester, [_book('dune')]);

    await tester.tap(find.bySemanticsLabel(RegExp('^Book dune')));
    await tester.pumpAndSettle();

    expect(find.text('detail dune'), findsOneWidget);
  });

  testWidgets('many years stack newest on top', (tester) async {
    await pumpShelf(tester, [
      _book('a', finishedAt: DateTime(2024, 2, 3)),
      _book('b', finishedAt: DateTime(2025, 8)),
      _book('c', finishedAt: DateTime(2026)),
      _book('d', finishedAt: DateTime(2026, 4)),
    ]);

    expect(find.text('4 finished'), findsOneWidget);
    expect(find.text('Since 2024'), findsOneWidget);
    final tops = [
      for (final year in ['2026', '2025', '2024'])
        tester.getTopLeft(find.text(year)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
  });

  testWidgets('a DNF book rests at the end of its row with a tag', (
    tester,
  ) async {
    await pumpShelf(tester, [
      _book('done', finishedAt: DateTime(2026, 2)),
      _book('stopped', status: BookStatus.dnf, finishedAt: DateTime(2026)),
    ]);

    expect(find.text('Resting'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Book stopped, Someone, Resting'),
      findsOneWidget,
    );
    expect(find.text('1 resting · since 2026'), findsOneWidget);
    final done = tester.getCenter(find.bySemanticsLabel(RegExp('^Book done')));
    final stopped = tester.getCenter(
      find.bySemanticsLabel(RegExp('^Book stopped')),
    );
    expect(stopped.dx, greaterThan(done.dx));
  });

  testWidgets('a short row keeps the pile swipe', (tester) async {
    await pumpShelf(tester, [_book('dune')]);

    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(swipe.allowsAt(tester.getCenter(find.byType(ShelfPlank))), isTrue);
  });

  testWidgets('a long row scrolls sideways and keeps its own drag', (
    tester,
  ) async {
    await pumpShelf(tester, [
      for (var i = 0; i < 40; i++) _book('b$i', pages: 900),
    ]);

    final row = find.byType(SingleChildScrollView);
    expect(row, findsOneWidget);
    expect(swipe.allowsAt(tester.getCenter(row)), isFalse);
    expect(
      swipe.allowsAt(tester.getCenter(find.text('40 finished').first)),
      isTrue,
    );

    final last = find.bySemanticsLabel(RegExp('^Book b39'));
    final before = tester.getCenter(last).dx;
    await tester.drag(row, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(last).dx, lessThan(before));
  });
}
