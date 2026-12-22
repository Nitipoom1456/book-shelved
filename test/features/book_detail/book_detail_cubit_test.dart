import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBookRepository extends Mock implements BookRepository;

class _MockPileRepository extends Mock implements PileRepository;

final _now = DateTime(2026, 12, 10, 12);

Book _book({
  BookStatus status = BookStatus.dong,
  DateTime? purchasedAt,
  int? rating,
  String? notes,
}) => Book(
  id: 'dune',
  title: 'Dune',
  authors: const ['Frank Herbert'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime(2026, 12, 10),
  purchasedAt: purchasedAt,
  rating: rating,
  notes: notes,
);

void main() {
  late _MockBookRepository books;
  late StreamController<Book?> book;
  late StreamController<List<Book>> desk;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    books = _MockBookRepository();
    book = StreamController<Book?>.broadcast();
    desk = StreamController<List<Book>>.broadcast();
    when(() => books.watchBook('dune')).thenAnswer((_) => book.stream);
    when(books.watchDesk).thenAnswer((_) => desk.stream);
  });

  tearDown(() async {
    await book.close();
    await desk.close();
  });

  BookDetailCubit build({Book? initial}) => BookDetailCubit(
    books: books,
    bookId: 'dune',
    initial: initial,
    now: () => _now,
  );

  void answerStatus(BookStatus status) {
    when(() => books.changeStatus('dune', status))
        .thenAnswer((_) async => _book(status: status));
  }

  group('loading', () {
    test('starts ready when the book is handed over', () async {
      final cubit = build(initial: _book());

      expect(cubit.state.status, BookDetailStatus.ready);
      expect(cubit.state.book, _book());
      await cubit.close();
    });

    test('starts loading without a book', () async {
      final cubit = build();

      expect(cubit.state.status, BookDetailStatus.loading);
      expect(cubit.state.book, isNull);
      await cubit.close();
    });

    blocTest<BookDetailCubit, BookDetailState>(
      'shows the book from the repository and follows its changes',
      build: build,
      act: (_) async {
        book.add(_book());
        await pumpEventQueue();
        book.add(_book(status: BookStatus.reading));
      },
      expect: () => [
        BookDetailState(
          asOf: _now,
          status: BookDetailStatus.ready,
          book: _book(),
        ),
        BookDetailState(
          asOf: _now,
          status: BookDetailStatus.ready,
          book: _book(status: BookStatus.reading),
        ),
      ],
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'says not found when the book does not exist',
      build: build,
      act: (_) => book.add(null),
      expect: () => [
        BookDetailState(asOf: _now, status: BookDetailStatus.notFound),
      ],
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'fails when the book cannot be read',
      build: build,
      act: (_) => book.addError(Exception('disk')),
      expect: () => [
        BookDetailState(asOf: _now, status: BookDetailStatus.failure),
      ],
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'keeps showing a book it already has when the stream fails',
      build: () => build(initial: _book()),
      act: (_) => book.addError(Exception('disk')),
      expect: () => <BookDetailState>[],
    );
  });

  group('desk', () {
    blocTest<BookDetailCubit, BookDetailState>(
      'is full with three books being read',
      build: () => build(initial: _book()),
      act: (_) => desk.add(List.filled(3, _book(status: BookStatus.reading))),
      verify: (cubit) {
        expect(cubit.state.deskCount, 3);
        expect(cubit.state.deskFull, isTrue);
      },
    );

    test('has room with fewer than three', () async {
      final cubit = build(initial: _book());
      desk.add([_book(status: BookStatus.reading)]);
      await pumpEventQueue();

      expect(cubit.state.deskFull, isFalse);
      await cubit.close();
    });
  });

  group('status actions', () {
    blocTest<BookDetailCubit, BookDetailState>(
      'start reading moves the book to the desk',
      setUp: () => answerStatus(BookStatus.reading),
      build: () => build(initial: _book()),
      act: (cubit) => cubit.startReading(),
      expect: () => [
        BookDetailState(
          asOf: _now,
          status: BookDetailStatus.ready,
          book: _book(),
          busy: true,
        ),
        BookDetailState(
          asOf: _now,
          status: BookDetailStatus.ready,
          book: _book(status: BookStatus.reading),
        ),
      ],
      verify: (_) =>
          verify(() => books.changeStatus('dune', BookStatus.reading))
              .called(1),
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'finish marks a reading book finished',
      setUp: () => answerStatus(BookStatus.finished),
      build: () => build(initial: _book(status: BookStatus.reading)),
      act: (cubit) => cubit.finish(),
      verify: (cubit) {
        verify(() => books.changeStatus('dune', BookStatus.finished)).called(1);
        expect(cubit.state.book!.status, BookStatus.finished);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'give up marks a reading book DNF',
      setUp: () => answerStatus(BookStatus.dnf),
      build: () => build(initial: _book(status: BookStatus.reading)),
      act: (cubit) => cubit.giveUp(),
      verify: (cubit) {
        verify(() => books.changeStatus('dune', BookStatus.dnf)).called(1);
        expect(cubit.state.book!.status, BookStatus.dnf);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'keep reading puts a DNF book back on the desk',
      setUp: () => answerStatus(BookStatus.reading),
      build: () => build(initial: _book(status: BookStatus.dnf)),
      act: (cubit) => cubit.keepReading(),
      verify: (cubit) {
        verify(() => books.changeStatus('dune', BookStatus.reading)).called(1);
        expect(cubit.state.book!.status, BookStatus.reading);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'back to the pile returns a DNF book to its pile',
      setUp: () => answerStatus(BookStatus.dong),
      build: () => build(initial: _book(status: BookStatus.dnf)),
      act: (cubit) => cubit.backToPile(),
      verify: (cubit) {
        verify(() => books.changeStatus('dune', BookStatus.dong)).called(1);
        expect(cubit.state.book!.status, BookStatus.dong);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'reports a full desk',
      setUp: () =>
          when(() => books.changeStatus('dune', BookStatus.reading))
              .thenThrow(const DeskFull()),
      build: () => build(initial: _book()),
      act: (cubit) => cubit.startReading(),
      skip: 1,
      expect: () => [
        BookDetailState(
          asOf: _now,
          status: BookDetailStatus.ready,
          book: _book(),
          problem: BookDetailProblem.deskFull,
        ),
      ],
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'reports any other failure as a failed save',
      setUp: () =>
          when(() => books.changeStatus('dune', BookStatus.reading))
              .thenThrow(Exception('disk')),
      build: () => build(initial: _book()),
      act: (cubit) => cubit.startReading(),
      verify: (cubit) {
        expect(cubit.state.problem, BookDetailProblem.saveFailed);
        expect(cubit.state.busy, isFalse);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'ignores a second tap while the first is saving',
      setUp: () => answerStatus(BookStatus.reading),
      build: () => build(initial: _book()),
      act: (cubit) => Future.wait([cubit.startReading(), cubit.startReading()]),
      verify: (_) =>
          verify(() => books.changeStatus('dune', BookStatus.reading))
              .called(1),
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'does nothing before the book has loaded',
      build: build,
      act: (cubit) => cubit.startReading(),
      expect: () => <BookDetailState>[],
      verify: (_) => verifyNever(() => books.changeStatus(any(), any())),
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'clears the problem once it was shown',
      seed: () => BookDetailState(
        asOf: _now,
        status: BookDetailStatus.ready,
        book: _book(),
        problem: BookDetailProblem.deskFull,
      ),
      build: () => build(initial: _book()),
      act: (cubit) => cubit.problemShown(),
      expect: () => [
        BookDetailState(
          asOf: _now,
          status: BookDetailStatus.ready,
          book: _book(),
        ),
      ],
    );
  });

  group('review', () {
    blocTest<BookDetailCubit, BookDetailState>(
      'rates a finished book',
      setUp: () => when(
        () => books.rate('dune', 4),
      ).thenAnswer((_) async => _book(status: BookStatus.finished, rating: 4)),
      build: () => build(initial: _book(status: BookStatus.finished)),
      act: (cubit) => cubit.rate(4),
      verify: (cubit) => expect(cubit.state.book!.rating, 4),
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'tapping the current rating again clears it',
      setUp: () =>
          when(() => books.rate('dune', null))
              .thenAnswer((_) async => _book(status: BookStatus.finished)),
      build: () =>
          build(initial: _book(status: BookStatus.finished, rating: 4)),
      act: (cubit) => cubit.rate(4),
      verify: (cubit) {
        verify(() => books.rate('dune', null)).called(1);
        expect(cubit.state.book!.rating, isNull);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'saves changed notes',
      setUp: () => when(() => books.saveNotes('dune', 'ชอบมาก')).thenAnswer(
        (_) async => _book(status: BookStatus.finished, notes: 'ชอบมาก'),
      ),
      build: () => build(initial: _book(status: BookStatus.finished)),
      act: (cubit) => cubit.saveNotes('ชอบมาก'),
      verify: (cubit) => expect(cubit.state.book!.notes, 'ชอบมาก'),
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'the finish review saves the stars and the note',
      setUp: () {
        when(() => books.rate('dune', 4)).thenAnswer(
          (_) async => _book(status: BookStatus.finished, rating: 4),
        );
        when(() => books.saveNotes('dune', 'Loved it')).thenAnswer(
          (_) async =>
              _book(status: BookStatus.finished, rating: 4, notes: 'Loved it'),
        );
      },
      build: () => build(initial: _book(status: BookStatus.finished)),
      act: (cubit) => cubit.review(rating: 4, notes: 'Loved it'),
      verify: (cubit) {
        expect(cubit.state.book!.rating, 4);
        expect(cubit.state.book!.notes, 'Loved it');
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'the finish review leaves an unchanged rating alone',
      build: () =>
          build(initial: _book(status: BookStatus.finished, rating: 4)),
      act: (cubit) => cubit.review(rating: 4),
      verify: (_) {
        verifyNever(() => books.rate(any(), any()));
        verifyNever(() => books.saveNotes(any(), any()));
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'after a re-read the finish review can clear the old rating and note',
      setUp: () {
        when(() => books.rate('dune', null)).thenAnswer(
          (_) async => _book(status: BookStatus.finished, notes: 'Old'),
        );
        when(() => books.saveNotes('dune', ''))
            .thenAnswer((_) async => _book(status: BookStatus.finished));
      },
      build: () => build(
        initial: _book(status: BookStatus.finished, rating: 4, notes: 'Old'),
      ),
      act: (cubit) => cubit.review(),
      verify: (cubit) {
        expect(cubit.state.book!.rating, isNull);
        expect(cubit.state.book!.notes, isNull);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'an empty finish review saves nothing',
      build: () => build(initial: _book(status: BookStatus.finished)),
      act: (cubit) => cubit.review(notes: '  '),
      expect: () => <BookDetailState>[],
      verify: (_) {
        verifyNever(() => books.rate(any(), any()));
        verifyNever(() => books.saveNotes(any(), any()));
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'skips notes that did not change',
      build: () => build(
        initial: _book(status: BookStatus.finished, notes: 'Good'),
      ),
      act: (cubit) => cubit.saveNotes(' Good '),
      verify: (_) => verifyNever(() => books.saveNotes(any(), any())),
    );
  });

  group('derived values', () {
    test('counts days in the pile up to now', () async {
      final cubit = build(initial: _book(purchasedAt: DateTime(2026, 5, 9)));

      expect(cubit.state.daysInPile, 215);
      await cubit.close();
    });

    test('a dong book carries its spine age into the hero', () async {
      final cubit = build(initial: _book(purchasedAt: DateTime(2024, 12, 10)));

      expect(cubit.state.spineAge, 1);
      await cubit.close();
    });

    test('a book off the pile has a clean spine', () async {
      final cubit = build(
        initial: _book(
          status: BookStatus.reading,
          purchasedAt: DateTime(2024, 12, 10),
        ),
      );

      expect(cubit.state.spineAge, 0);
      await cubit.close();
    });
  });
  group('pile', () {
    final work = Pile(
      id: 'work',
      name: 'Work',
      sortOrder: 1,
      createdAt: DateTime(2026),
    );
    final main = Pile(
      id: Pile.defaultId,
      name: 'Main',
      sortOrder: 0,
      createdAt: DateTime(2026),
    );
    final wishlist = Pile(
      id: Pile.defaultWishId,
      name: 'Wishlist',
      sortOrder: 2,
      createdAt: DateTime(2026),
      kind: PileKind.wish,
    );
    late _MockPileRepository piles;

    setUp(() {
      piles = _MockPileRepository();
      when(piles.watchPiles)
          .thenAnswer((_) => Stream.value([main, work, wishlist]));
      when(piles.watchStackCounts).thenAnswer((_) => Stream.value({'work': 4}));
    });

    BookDetailCubit withPiles(Book initial) => BookDetailCubit(
      books: books,
      piles: piles,
      bookId: 'dune',
      initial: initial,
      now: () => _now,
    );

    test('lists the piles of the same kind to move to', () async {
      final cubit = withPiles(_book());
      await pumpEventQueue();

      expect(cubit.state.pile, main);
      expect(cubit.state.movableTo, [main, work]);
      expect(cubit.state.pileCounts, {'work': 4});
      await cubit.close();
    });

    test('a finished book has no pile to move to', () async {
      final cubit = withPiles(_book(status: BookStatus.finished));
      await pumpEventQueue();

      expect(cubit.state.movableTo, isEmpty);
      await cubit.close();
    });

    blocTest<BookDetailCubit, BookDetailState>(
      'moveTo moves the book through the repository',
      setUp: () => when(() => books.moveToPile('dune', 'work')).thenAnswer(
        (_) async => Book(
          id: 'dune',
          title: 'Dune',
          authors: const ['Frank Herbert'],
          status: BookStatus.dong,
          pileId: 'work',
          addedAt: DateTime(2026, 12, 10),
        ),
      ),
      build: () => withPiles(_book()),
      act: (cubit) => cubit.moveTo('work'),
      verify: (cubit) {
        verify(() => books.moveToPile('dune', 'work')).called(1);
        expect(cubit.state.book?.pileId, 'work');
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'moveTo the pile it is in does nothing',
      build: () => withPiles(_book()),
      act: (cubit) => cubit.moveTo(Pile.defaultId),
      verify: (_) => verifyNever(() => books.moveToPile(any(), any())),
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'a refused move shows a problem',
      setUp: () =>
          when(() => books.moveToPile(any(), any()))
              .thenThrow(const PileNotFound('work')),
      build: () => withPiles(_book()),
      act: (cubit) => cubit.moveTo('work'),
      verify: (cubit) =>
          expect(cubit.state.problem, BookDetailProblem.saveFailed),
    );
  });

  group('bought it', () {
    final bought = _book(purchasedAt: DateTime(2026, 12, 16));

    setUp(
      () => when(
        () => books.markBought(
          'dune',
          price: any(named: 'price'),
          purchasedAt: any(named: 'purchasedAt'),
          targetPileId: any(named: 'targetPileId'),
        ),
      ).thenAnswer((_) async => bought),
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'marks a wish bought, hands back the book and keeps showing the wish',
      build: () => build(initial: _book(status: BookStatus.wish)),
      act: (cubit) async {
        final result = await cubit.markBought(
          price: 420,
          purchasedAt: DateTime(2026, 12, 16),
          pileId: 'work',
        );
        expect(result, bought);
        book.add(bought);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) {
        verify(
          () => books.markBought(
            'dune',
            price: 420,
            purchasedAt: DateTime(2026, 12, 16),
            targetPileId: 'work',
          ),
        ).called(1);
        expect(cubit.state.book?.status, BookStatus.wish);
        expect(cubit.state.purchased, isTrue);
        expect(cubit.state.busy, isTrue);
      },
    );

    blocTest<BookDetailCubit, BookDetailState>(
      'a refused purchase hands back nothing and shows a problem',
      setUp: () => when(
        () => books.markBought(
          any(),
          price: any(named: 'price'),
          purchasedAt: any(named: 'purchasedAt'),
          targetPileId: any(named: 'targetPileId'),
        ),
      ).thenThrow(const PileNotFound('work')),
      build: () => build(initial: _book(status: BookStatus.wish)),
      act: (cubit) async {
        final result = await cubit.markBought(
          purchasedAt: DateTime(2026, 12, 16),
          pileId: 'work',
        );
        expect(result, isNull);
      },
      verify: (cubit) {
        expect(cubit.state.problem, BookDetailProblem.saveFailed);
        expect(cubit.state.book?.status, BookStatus.wish);
      },
    );
  });

  blocTest<BookDetailCubit, BookDetailState>(
    'the size and the spine photo are saved on the book',
    setUp: () {
      when(() => books.setSizeClass('dune', any()))
          .thenAnswer((_) async => _book());
      when(() => books.setSpinePhoto('dune', any()))
          .thenAnswer((_) async => _book());
    },
    build: () => build(initial: _book()),
    act: (cubit) async {
      await cubit.changeSize(SizeClass.pocket);
      await cubit.changeSize(null);
      await cubit.changeSpinePhoto('spine.png');
      await cubit.changeSpinePhoto(null);
    },
    verify: (_) => verifyInOrder([
      () => books.setSizeClass('dune', SizeClass.pocket),
      () => books.setSizeClass('dune', null),
      () => books.setSpinePhoto('dune', 'spine.png'),
      () => books.setSpinePhoto('dune', null),
    ]),
  );
}
