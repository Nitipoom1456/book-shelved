import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_cubit.dart';
import 'package:book_shelved/features/explore/explore_dealer.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const Set<ExploreGenre> _picked = {
  ExploreGenre.history,
  ExploreGenre.travel,
  ExploreGenre.food,
};

CatalogBook _book(int i) => CatalogBook(
  title: 'Book $i',
  authors: ['Author $i'],
  isbn: '978${i.toString().padLeft(10, '0')}',
  googleBooksId: 'vol$i',
);

final _owned = Book(
  id: 'owned',
  title: 'Book 0',
  authors: const ['Author 0'],
  status: BookStatus.finished,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDependencies dependencies;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 12, 20, 21);
    dependencies = AppDependencies();
    dependencies.explore
      ..now = (() => now)
      ..picked = _picked;
    when(dependencies.piles.watchPiles)
        .thenAnswer((_) => Stream.value([mainPile, wishlistPile]));
    when(() => dependencies.catalog.browse(any()))
        .thenAnswer((_) async => [for (var i = 0; i < 30; i++) _book(i)]);
    when(() => dependencies.books.undoAdd(any())).thenAnswer((_) async {});
    var ids = 0;
    when(() => dependencies.books.addBook(any())).thenAnswer(
      (call) async => storedBook(
        call.positionalArguments.single as NewBook,
        id: 'added-${ids++}',
      ),
    );
  });

  ExploreCubit build({bool preferThai = false}) => ExploreCubit(
    preferThai: preferThai,
    books: dependencies.books,
    piles: dependencies.piles,
    explore: dependencies.explore,
    catalog: dependencies.catalog,
    spineColors: dependencies.spineColors,
    entitlements: dependencies.entitlements,
    now: () => now,
  );

  Future<void> settle() => pumpEventQueue();

  void ownFirst() => when(
    () => dependencies.books.findDuplicate(
      isbn: any(named: 'isbn'),
      title: any(named: 'title'),
      authors: any(named: 'authors'),
    ),
  ).thenAnswer((_) async => _owned);

  Future<ExploreCubit> opened({bool preferThai = false}) async {
    final cubit = build(preferThai: preferThai);
    addTearDown(cubit.close);
    await cubit.start();
    return cubit;
  }

  group('opening', () {
    blocTest<ExploreCubit, ExploreState>(
      'asks a new user for three genres, then deals',
      setUp: () => dependencies.explore.picked = {},
      build: build,
      act: (cubit) async {
        await cubit.start();
        expect(cubit.state.stage, ExploreStage.picking);
        cubit
          ..toggleGenre(ExploreGenre.history)
          ..toggleGenre(ExploreGenre.travel);
        await cubit.confirmGenres();
        expect(cubit.state.stage, ExploreStage.picking);
        cubit
          ..toggleGenre(ExploreGenre.food)
          ..toggleGenre(ExploreGenre.poetry);
        expect(cubit.state.picked, _picked);
        await cubit.confirmGenres();
      },
      verify: (cubit) {
        expect(cubit.state.stage, ExploreStage.ready);
        expect(cubit.state.cards, isNotEmpty);
        expect(dependencies.explore.picked, _picked);
      },
    );

    blocTest<ExploreCubit, ExploreState>(
      'skips the genres for someone with three books',
      setUp: () {
        dependencies.explore.picked = {};
        when(() => dependencies.books.booksWithStatus(any())).thenAnswer(
          (_) async => [
            for (final id in ['a', 'b', 'c'])
              storedBook(NewBook(title: id), id: id),
          ],
        );
      },
      build: build,
      act: (cubit) => cubit.start(),
      verify: (cubit) => expect(cubit.state.stage, ExploreStage.ready),
    );

    test('saved cards are enough to open without the network', () async {
      final first = await opened();
      await first.close();
      clearInteractions(dependencies.catalog);

      final second = await opened();

      expect(second.state.stage, ExploreStage.ready);
      verifyNever(() => dependencies.catalog.browse(any()));
    });

    test('switching to Thai looks for Thai books past a full deck', () async {
      final english = await opened();
      await english.close();
      clearInteractions(dependencies.catalog);

      final thai = await opened(preferThai: true);

      verify(
        () => dependencies.catalog.browse(
          any(that: predicate<BrowseQuery>((query) => query.language == 'th')),
        ),
      ).called(greaterThan(0));
      expect(
        thai.state.cards.map((card) => card.book.language),
        contains('th'),
      );

      await thai.close();
      final again = await opened();
      expect(
        again.state.cards
            .where((card) => card.reason is! FavouriteReason)
            .map((card) => card.book.language),
        isNot(contains('th')),
      );
    });
  });

  group('swiping', () {
    test('right adds the book to the wish pile it was opened on', () async {
      final cubit = await opened();
      final card = cubit.state.top!;

      expect(cubit.swipe(SwipeDirection.want), isTrue);
      await settle();

      final saved = dependencies.savedBook;
      expect(saved.title, card.book.title);
      expect(saved.pileId, Pile.defaultWishId);
      expect(saved.purchasedAt, isNull);
      expect(dependencies.explore.history.single.bookKey, card.key);
      expect(cubit.state.result?.outcome, AddBookOutcome.added);
      expect(cubit.state.result?.book.title, card.book.title);
    });

    test('up adds the book to the main pile, without landing', () async {
      final cubit = await opened()
        ..swipe(SwipeDirection.have);
      await settle();

      expect(dependencies.savedBook.pileId, Pile.defaultId);
      expect(cubit.state.result, isNull);
    });

    test('left only remembers the skip', () async {
      final cubit = await opened()
        ..swipe(SwipeDirection.skip);
      await settle();

      verifyNever(() => dependencies.books.addBook(any()));
      expect(
        dependencies.explore.history.single.direction,
        SwipeDirection.skip,
      );
      expect(cubit.state.canUndo, isTrue);
    });

    test('a book that cannot be saved comes back for free', () async {
      when(() => dependencies.books.addBook(any())).thenThrow(Exception());
      final cubit = await opened();
      final card = cubit.state.top;

      cubit.swipe(SwipeDirection.want);
      await settle();

      expect(cubit.state.top, card);
      expect(cubit.state.left, 12);
      expect(cubit.state.failures, 1);
      expect(dependencies.explore.history, isEmpty);
    });
  });

  group('undo', () {
    test('puts the card back, removes the book, returns the swipe', () async {
      final cubit = await opened();
      final card = cubit.state.top;
      cubit.swipe(SwipeDirection.want);
      await settle();
      expect(cubit.state.left, 11);

      await cubit.undo();

      expect(cubit.state.top, card);
      expect(cubit.state.left, 12);
      expect(cubit.state.result, isNull);
      expect(cubit.state.canUndo, isFalse);
      expect(dependencies.explore.history, isEmpty);
      verify(() => dependencies.books.undoAdd('added-0')).called(1);
    });

    test('the book wished before still lands', () async {
      final cubit = await opened()
        ..swipe(SwipeDirection.want);
      await settle();
      cubit.swipe(SwipeDirection.want);
      await settle();

      await cubit.undo();

      expect(cubit.state.result?.book.id, 'added-0');
    });
  });

  group('the daily limit', () {
    Future<void> swipeTimes(ExploreCubit cubit, int times) async {
      for (var i = 0; i < times; i++) {
        cubit.swipe(SwipeDirection.skip);
        await settle();
      }
    }

    test('stops after 12 swipes, and undo gives one back', () async {
      final cubit = await opened();
      await swipeTimes(cubit, 12);

      expect(cubit.state.limitReached, isTrue);
      expect(cubit.state.top, isNull);
      expect(cubit.swipe(SwipeDirection.skip), isFalse);

      await cubit.undo();

      expect(cubit.state.left, 1);
      expect(cubit.state.top, isNotNull);
      expect(cubit.state.next, isNull);
    });

    test('closing and opening again does not give more', () async {
      final first = await opened();
      await swipeTimes(first, 5);
      await first.close();

      expect((await opened()).state.left, 7);
    });

    test('yesterday does not count', () async {
      final first = await opened();
      await swipeTimes(first, 5);
      await first.close();
      now = DateTime(2026, 12, 21, 0, 0, 1);

      expect((await opened()).state.left, 12);
    });

    test('starts over at local midnight while open', () {
      fakeAsync((async) {
        final started = now;
        final cubit = build();
        now = started;
        cubit.start().ignore();
        async.flushMicrotasks();
        for (var i = 0; i < 12; i++) {
          cubit.swipe(SwipeDirection.skip);
          async.flushMicrotasks();
        }
        now = DateTime(2026, 12, 21);
        async.elapse(const Duration(hours: 3));

        expect(cubit.state.left, 12);
        cubit.close().ignore();
        async.flushMicrotasks();
      });
    });

    test('lifetime has none', () async {
      dependencies.entitlements.setForDevelopment(Entitlement.lifetime);
      final cubit = await opened();
      await swipeTimes(cubit, 15);

      expect(cubit.state.left, isNull);
      expect(cubit.state.top, isNotNull);
    });
  });

  group('a book they already have', () {
    setUp(ownFirst);

    Future<(ExploreCubit, Object?)> asked() async {
      final cubit = await opened();
      final card = cubit.state.top;
      cubit.swipe(SwipeDirection.want);
      await settle();
      expect(cubit.state.duplicate, _owned);
      return (cubit, card);
    }

    test('cancel returns the card and costs nothing', () async {
      final (cubit, card) = await asked();

      cubit.keepDuplicate();

      expect(cubit.state.top, card);
      expect(cubit.state.left, 12);
      expect(cubit.state.duplicate, isNull);
      expect(dependencies.explore.history, isEmpty);
    });

    test('another copy is added like any swipe', () async {
      final (cubit, _) = await asked();

      await cubit.addAnotherCopy();

      expect(dependencies.savedBook.pileId, Pile.defaultWishId);
      expect(cubit.state.canUndo, isTrue);
    });

    test('go to it leaves for the book', () async {
      final (cubit, _) = await asked();

      await cubit.goToDuplicate();

      expect(cubit.state.leaving, (book: _owned, outcome: AddBookOutcome.goTo));
      expect(cubit.state.canUndo, isFalse);
    });

    test('read again brings the same book back and leaves', () async {
      when(() => dependencies.books.readAgain('owned'))
          .thenAnswer((_) async => _owned);
      final (cubit, _) = await asked();

      expect(await cubit.returnDuplicateToPile(), isTrue);

      expect(cubit.state.leaving?.outcome, AddBookOutcome.added);
      verifyNever(() => dependencies.books.addBook(any()));
    });

    test('a move that fails keeps asking', () async {
      when(() => dependencies.books.readAgain('owned')).thenThrow(Exception());
      final (cubit, _) = await asked();

      expect(await cubit.returnDuplicateToPile(), isFalse);

      expect(cubit.state.duplicate, _owned);
      expect(cubit.state.leaving, isNull);
    });
  });

  group('offline', () {
    test('deals 12 saved cards, then more once back online', () async {
      when(() => dependencies.catalog.browse(any()))
          .thenThrow(const CatalogException('offline'));
      final cubit = await opened();

      expect(cubit.state.offline, isTrue);
      expect(cubit.state.cards, hasLength(ExploreDealer.offlineCards));

      when(() => dependencies.catalog.browse(any()))
          .thenAnswer((_) async => [for (var i = 0; i < 30; i++) _book(i)]);
      await cubit.resumed();

      expect(cubit.state.offline, isFalse);
      expect(cubit.state.cards.length, greaterThan(30));
    });

    test('details fall back to what the card knows', () async {
      when(() => dependencies.catalog.volume(any()))
          .thenThrow(const CatalogException('offline'));
      final cubit = await opened();

      expect(await cubit.details(_book(1)), _book(1));
    });
  });

  test('a book that was swiped in gets its real size', () async {
    const measured = BookDimensions(heightMm: 210);
    when(() => dependencies.books.setDimensions(any(), measured))
        .thenAnswer((_) async => storedBook(const NewBook(title: 'sized')));
    when(() => dependencies.catalog.volume(any())).thenAnswer(
      (_) async => const CatalogBook(
        googleBooksId: 'sized',
        title: 'sized',
        dimensions: measured,
      ),
    );
    final cubit = build();
    await cubit.start();
    cubit.swipe(SwipeDirection.want);
    await settle();

    verify(() => dependencies.books.setDimensions(any(), measured)).called(1);
    await cubit.close();
  });
}
