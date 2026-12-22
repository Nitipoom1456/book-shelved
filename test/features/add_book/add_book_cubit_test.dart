import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBooks extends Mock implements BookRepository;

class _MockPiles extends Mock implements PileRepository;

class _MockCatalog extends Mock implements BookCatalog;

class _MockCovers extends Mock implements CoverPhotoStore;

class _MockSpineColors extends Mock implements SpineColorService;

final _now = DateTime(2026, 12, 10, 15, 42);
final _today = DateTime(2026, 12, 10);

const _dune = CatalogBook(
  googleBooksId: 'gb-dune',
  title: 'Dune',
  authors: ['Frank Herbert'],
  pageCount: 412,
  coverUrl: 'https://books.example/dune.jpg',
  isbn: '9780441172719',
);

final _main = Pile(
  id: Pile.defaultId,
  name: 'Main',
  sortOrder: 0,
  createdAt: DateTime.utc(2026),
);
final _work = Pile(
  id: 'work',
  name: 'Work',
  sortOrder: 1,
  createdAt: DateTime.utc(2026),
);
final _wishlist = Pile(
  id: Pile.defaultWishId,
  name: 'Wishlist',
  sortOrder: 2,
  createdAt: DateTime.utc(2026),
  kind: PileKind.wish,
);
final _someday = Pile(
  id: 'someday',
  name: 'Someday',
  sortOrder: 3,
  createdAt: DateTime.utc(2026),
  kind: PileKind.wish,
);

Book _stored(NewBook book) => Book(
  id: 'new-id',
  title: book.title,
  authors: book.authors,
  status: BookStatus.dong,
  pileId: book.pileId ?? Pile.defaultId,
  addedAt: DateTime.utc(2026, 12, 10),
  pageCount: book.pageCount,
  coverUrl: book.coverUrl,
  coverPath: book.coverPath,
  isbn: book.isbn,
  googleBooksId: book.googleBooksId,
  pricePaid: book.pricePaid,
  purchasedAt: book.purchasedAt,
  dimensions: book.dimensions,
  sizeClass: book.sizeClass,
  spinePhoto: book.spinePhoto,
);

void main() {
  late _MockBooks books;
  Book? owned;
  late _MockPiles piles;
  late _MockCatalog catalog;
  late _MockCovers covers;
  late _MockSpineColors spineColors;

  setUpAll(() {
    registerFallbackValue(const NewBook(title: 'fallback'));
    registerFallbackValue(_stored(const NewBook(title: 'fallback')));
    registerFallbackValue(CoverPhotoSource.camera);
    registerFallbackValue(BookDimensions.none);
  });

  setUp(() {
    owned = null;
    books = _MockBooks();
    piles = _MockPiles();
    catalog = _MockCatalog();
    covers = _MockCovers();
    spineColors = _MockSpineColors();
    when(() => piles.watchPiles()).thenAnswer((_) => const Stream.empty());
    when(
      () => books.findDuplicate(
        isbn: any(named: 'isbn'),
        title: any(named: 'title'),
        authors: any(named: 'authors'),
      ),
    ).thenAnswer((_) async => owned);
    when(() => books.addBook(any())).thenAnswer(
      (call) async => _stored(call.positionalArguments.single as NewBook),
    );
    when(() => catalog.volume(any())).thenAnswer((_) async => null);
    when(() => spineColors.ensureSpineColor(any()))
        .thenAnswer((call) async => call.positionalArguments.single as Book);
  });

  AddBookCubit build({String pileId = Pile.defaultId}) => AddBookCubit(
    books: books,
    piles: piles,
    pileId: pileId,
    catalog: catalog,
    covers: covers,
    spineColors: spineColors,
    now: () => _now,
  );

  NewBook savedBook() =>
      verify(() => books.addBook(captureAny())).captured.single as NewBook;

  test(
    'starts on search with today as the purchase date and the Main pile',
    () {
      final state = build().state;

      expect(state.step, AddBookStep.search);
      expect(state.purchasedAt, _today);
      expect(state.pileId, Pile.defaultId);
      expect(state.saveStatus, SaveStatus.idle);
    },
  );

  group('piles', () {
    blocTest<AddBookCubit, AddBookState>(
      'lists the piles it can add to',
      setUp: () =>
          when(() => piles.watchPiles())
              .thenAnswer((_) => Stream.value([_main, _work])),
      build: build,
      expect: () => [
        isA<AddBookState>()
            .having((s) => s.piles, 'piles', [_main, _work])
            .having((s) => s.pileName, 'pileName', 'Main'),
      ],
    );

    blocTest<AddBookCubit, AddBookState>(
      'leaves out wish piles',
      setUp: () =>
          when(() => piles.watchPiles())
              .thenAnswer((_) => Stream.value([_main, _wishlist, _work])),
      build: build,
      expect: () => [
        isA<AddBookState>().having((s) => s.piles, 'piles', [_main, _work]),
      ],
    );

    test('falls back to Main when the chosen pile disappears', () async {
      final controller = StreamController<List<Pile>>();
      when(() => piles.watchPiles()).thenAnswer((_) => controller.stream);
      final cubit = build();

      controller.add([_main, _work]);
      await Future<void>.delayed(Duration.zero);
      cubit.pileChanged('work');
      expect(cubit.state.pileName, 'Work');

      controller.add([_main]);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.pileId, Pile.defaultId);

      await cubit.close();
      await controller.close();
    });

    blocTest<AddBookCubit, AddBookState>(
      'opened on a wish pile, it adds a wanted book there',
      setUp: () =>
          when(() => piles.watchPiles())
              .thenAnswer((_) => Stream.value([_main, _wishlist, _someday])),
      build: () => build(pileId: 'someday'),
      expect: () => [
        isA<AddBookState>()
            .having((s) => s.kind, 'kind', PileKind.wish)
            .having((s) => s.pileId, 'pileId', 'someday')
            .having((s) => s.piles, 'piles', [_wishlist, _someday]),
      ],
    );

    blocTest<AddBookCubit, AddBookState>(
      'Want it switches to the wish piles and Bought it comes back',
      setUp: () =>
          when(() => piles.watchPiles())
              .thenAnswer((_) => Stream.value([_main, _work, _wishlist])),
      build: () => build(pileId: 'work'),
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        cubit
          ..kindChanged(PileKind.wish)
          ..kindChanged(PileKind.wish)
          ..kindChanged(PileKind.dong);
      },
      skip: 1,
      expect: () => [
        isA<AddBookState>()
            .having((s) => s.kind, 'kind', PileKind.wish)
            .having((s) => s.pileId, 'pileId', Pile.defaultWishId)
            .having((s) => s.piles, 'piles', [_wishlist]),
        isA<AddBookState>()
            .having((s) => s.kind, 'kind', PileKind.dong)
            .having((s) => s.pileId, 'pileId', 'work'),
      ],
    );

    blocTest<AddBookCubit, AddBookState>(
      'a wanted book is saved without a price or purchase date',
      setUp: () =>
          when(() => piles.watchPiles())
              .thenAnswer((_) => Stream.value([_main, _wishlist])),
      build: build,
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        await cubit.chooseResult(_dune);
        cubit
          ..priceChanged('350')
          ..kindChanged(PileKind.wish);
        await cubit.save();
      },
      verify: (_) {
        final book = savedBook();
        expect(book.pileId, Pile.defaultWishId);
        expect(book.pricePaid, isNull);
        expect(book.purchasedAt, isNull);
      },
    );
  });

  group('search path', () {
    blocTest<AddBookCubit, AddBookState>(
      'choosing a result moves to confirm with the book filled in',
      build: build,
      act: (cubit) => cubit.chooseResult(_dune),
      verify: (cubit) {
        expect(cubit.state.step, AddBookStep.confirm);
        expect(
          cubit.state.draft,
          const BookDraft(
            title: 'Dune',
            authors: ['Frank Herbert'],
            pageCount: 412,
            coverUrl: 'https://books.example/dune.jpg',
            isbn: '9780441172719',
            googleBooksId: 'gb-dune',
          ),
        );
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'saves the book with price, date and pile',
      setUp: () =>
          when(() => piles.watchPiles())
              .thenAnswer((_) => Stream.value([_main, _work])),
      build: build,
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        await cubit.chooseResult(_dune);
        cubit
          ..priceChanged('1,250.50')
          ..purchaseDateChanged(DateTime(2026, 11, 3, 18, 30))
          ..pileChanged('work');
        await cubit.save();
      },
      verify: (cubit) {
        expect(
          savedBook(),
          NewBook(
            title: 'Dune',
            authors: const ['Frank Herbert'],
            pileId: 'work',
            pageCount: 412,
            coverUrl: 'https://books.example/dune.jpg',
            isbn: '9780441172719',
            googleBooksId: 'gb-dune',
            pricePaid: 1250.5,
            purchasedAt: DateTime(2026, 11, 3),
          ),
        );
        expect(cubit.state.saveStatus, SaveStatus.saved);
        expect(cubit.state.saved?.id, 'new-id');
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'goes through saving before saved',
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        await cubit.save();
      },
      skip: 1,
      expect: () => [
        isA<AddBookState>().having(
          (s) => s.saveStatus,
          'saveStatus',
          SaveStatus.saving,
        ),
        isA<AddBookState>().having(
          (s) => s.saveStatus,
          'saveStatus',
          SaveStatus.saved,
        ),
      ],
    );

    blocTest<AddBookCubit, AddBookState>(
      'starts the spine color extraction for the new book',
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        await cubit.save();
      },
      verify: (_) => verify(
        () => spineColors.ensureSpineColor(
          any(that: isA<Book>().having((b) => b.id, 'id', 'new-id')),
        ),
      ).called(1),
    );

    blocTest<AddBookCubit, AddBookState>(
      'still counts as saved when the spine color fails',
      setUp: () =>
          when(() => spineColors.ensureSpineColor(any()))
              .thenAnswer((_) async => throw const BookNotFound('new-id')),
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        await cubit.save();
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) => expect(cubit.state.saveStatus, SaveStatus.saved),
    );

    blocTest<AddBookCubit, AddBookState>(
      'reports a failed save and lets the person try again',
      setUp: () =>
          when(() => books.addBook(any()))
              .thenAnswer((_) async => throw Exception('disk full')),
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        await cubit.save();
      },
      verify: (cubit) {
        expect(cubit.state.saveStatus, SaveStatus.failed);
        verifyNever(() => spineColors.ensureSpineColor(any()));
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'an empty price means no price',
      build: build,
      act: (cubit) => cubit
        ..priceChanged('99')
        ..priceChanged(''),
      verify: (cubit) => expect(cubit.state.pricePaid, isNull),
    );

    blocTest<AddBookCubit, AddBookState>(
      'back returns to search',
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        cubit.backToSearch();
      },
      verify: (cubit) => expect(cubit.state.step, AddBookStep.search),
    );
  });

  group('scan path', () {
    blocTest<AddBookCubit, AddBookState>(
      'a found ISBN goes straight to confirm',
      setUp: () =>
          when(() => catalog.lookupIsbn('9780441172719'))
              .thenAnswer((_) async => [_dune]),
      build: build,
      act: (cubit) async {
        cubit.openScanner();
        await cubit.isbnScanned('9780441172719');
      },
      expect: () => [
        isA<AddBookState>().having((s) => s.step, 'step', AddBookStep.scan),
        isA<AddBookState>()
            .having((s) => s.lookup, 'lookup', IsbnLookup.lookingUp)
            .having((s) => s.scannedIsbn, 'scannedIsbn', '9780441172719'),
        isA<AddBookState>()
            .having((s) => s.step, 'step', AddBookStep.confirm)
            .having((s) => s.draft.title, 'title', 'Dune')
            .having((s) => s.lookup, 'lookup', IsbnLookup.idle),
      ],
    );

    blocTest<AddBookCubit, AddBookState>(
      'keeps the scanned ISBN when the catalog has none',
      setUp: () => when(() => catalog.lookupIsbn(any())).thenAnswer(
        (_) async => [const CatalogBook(googleBooksId: 'x', title: 'X')],
      ),
      build: build,
      act: (cubit) => cubit.isbnScanned('9780441172719'),
      verify: (cubit) => expect(cubit.state.draft.isbn, '9780441172719'),
    );

    blocTest<AddBookCubit, AddBookState>(
      'an unknown ISBN opens manual entry with the ISBN filled in',
      setUp: () =>
          when(() => catalog.lookupIsbn(any())).thenAnswer((_) async => []),
      build: build,
      act: (cubit) => cubit.isbnScanned('9786160000004'),
      verify: (cubit) {
        expect(cubit.state.step, AddBookStep.manual);
        expect(cubit.state.draft.isbn, '9786160000004');
        expect(cubit.state.notFoundIsbn, '9786160000004');
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'a failed lookup stays on the scanner and can be retried',
      setUp: () =>
          when(() => catalog.lookupIsbn(any()))
              .thenAnswer((_) async => throw const CatalogException('offline')),
      build: build,
      act: (cubit) async {
        cubit.openScanner();
        await cubit.isbnScanned('9780441172719');
        when(() => catalog.lookupIsbn(any())).thenAnswer((_) async => [_dune]);
        await cubit.retryLookup();
      },
      expect: () => [
        isA<AddBookState>().having((s) => s.step, 'step', AddBookStep.scan),
        isA<AddBookState>().having(
          (s) => s.lookup,
          'lookup',
          IsbnLookup.lookingUp,
        ),
        isA<AddBookState>()
            .having((s) => s.step, 'step', AddBookStep.scan)
            .having((s) => s.lookup, 'lookup', IsbnLookup.failed),
        isA<AddBookState>().having(
          (s) => s.lookup,
          'lookup',
          IsbnLookup.lookingUp,
        ),
        isA<AddBookState>().having((s) => s.step, 'step', AddBookStep.confirm),
      ],
    );

    blocTest<AddBookCubit, AddBookState>(
      'ignores more barcodes while one is being looked up',
      setUp: () => when(() => catalog.lookupIsbn(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return [_dune];
      }),
      build: build,
      act: (cubit) => Future.wait([
        cubit.isbnScanned('9780441172719'),
        cubit.isbnScanned('9780441172719'),
      ]),
      verify: (_) => verify(() => catalog.lookupIsbn(any())).called(1),
    );
  });

  group('manual path', () {
    blocTest<AddBookCubit, AddBookState>(
      'starts with the title the person searched for',
      build: build,
      act: (cubit) => cubit.enterManually(title: '  ฆาตกรรมกลางกรุง '),
      verify: (cubit) {
        expect(cubit.state.step, AddBookStep.manual);
        expect(cubit.state.draft.title, 'ฆาตกรรมกลางกรุง');
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'needs only a title',
      build: build,
      act: (cubit) async {
        cubit
          ..enterManually()
          ..titleChanged('A Thai novel');
        await cubit.save();
      },
      verify: (cubit) {
        final book = savedBook();
        expect(book.title, 'A Thai novel');
        expect(book.authors, isEmpty);
        expect(book.pageCount, isNull);
        expect(book.isbn, isNull);
        expect(book.pileId, Pile.defaultId);
        expect(book.purchasedAt, _today);
        expect(cubit.state.saveStatus, SaveStatus.saved);
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'refuses a blank title and shows the error until one is typed',
      build: build,
      act: (cubit) async {
        cubit
          ..enterManually()
          ..titleChanged('   ');
        await cubit.save();
        expect(cubit.state.showTitleError, isTrue);
        cubit.titleChanged('Dune');
      },
      verify: (cubit) {
        verifyNever(() => books.addBook(any()));
        expect(cubit.state.showTitleError, isFalse);
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'reads authors, page count and ISBN from the form',
      build: build,
      act: (cubit) async {
        cubit
          ..enterManually()
          ..titleChanged('Good Omens')
          ..authorsChanged('Terry Pratchett,  Neil Gaiman , ')
          ..pageCountChanged(' 412 ')
          ..isbnChanged('978-0-441-17271-9');
        await cubit.save();
      },
      verify: (_) {
        final book = savedBook();
        expect(book.authors, ['Terry Pratchett', 'Neil Gaiman']);
        expect(book.pageCount, 412);
        expect(book.isbn, '9780441172719');
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'ignores a page count that is not a positive number',
      build: build,
      act: (cubit) => cubit
        ..enterManually()
        ..pageCountChanged('300')
        ..pageCountChanged('0'),
      verify: (cubit) => expect(cubit.state.draft.pageCount, isNull),
    );

    blocTest<AddBookCubit, AddBookState>(
      'adds the cover photo the person picks',
      setUp: () =>
          when(() => covers.pick(CoverPhotoSource.camera))
              .thenAnswer((_) async => '/docs/covers/a.jpg'),
      build: build,
      act: (cubit) async {
        cubit
          ..enterManually()
          ..titleChanged('Zine');
        await cubit.pickCover(CoverPhotoSource.camera);
        await cubit.save();
      },
      verify: (_) => expect(savedBook().coverPath, '/docs/covers/a.jpg'),
    );

    blocTest<AddBookCubit, AddBookState>(
      'keeps the old cover when the person cancels the picker',
      setUp: () {
        var calls = 0;
        when(
          () => covers.pick(any()),
        ).thenAnswer((_) async => calls++ == 0 ? '/docs/covers/a.jpg' : null);
      },
      build: build,
      act: (cubit) async {
        cubit.enterManually();
        await cubit.pickCover(CoverPhotoSource.gallery);
        await cubit.pickCover(CoverPhotoSource.gallery);
      },
      verify: (cubit) =>
          expect(cubit.state.draft.coverPath, '/docs/covers/a.jpg'),
    );

    blocTest<AddBookCubit, AddBookState>(
      'removes the cover photo',
      setUp: () =>
          when(() => covers.pick(any()))
              .thenAnswer((_) async => '/docs/covers/a.jpg'),
      build: build,
      act: (cubit) async {
        cubit.enterManually();
        await cubit.pickCover(CoverPhotoSource.gallery);
        cubit.removeCover();
      },
      verify: (cubit) => expect(cubit.state.draft.coverPath, isNull),
    );

    blocTest<AddBookCubit, AddBookState>(
      'tells the page when camera access is denied',
      setUp: () => when(() => covers.pick(CoverPhotoSource.camera)).thenAnswer(
        (_) async =>
            throw const CoverPhotoAccessDenied(CoverPhotoSource.camera),
      ),
      build: build,
      act: (cubit) async {
        cubit.enterManually();
        await cubit.pickCover(CoverPhotoSource.camera);
      },
      verify: (cubit) {
        expect(cubit.state.coverAccessDenied, CoverPhotoSource.camera);
        expect(cubit.state.draft.coverPath, isNull);
      },
    );
  });

  group('a book the user already has', () {
    Book has(BookStatus status) => Book(
      id: 'owned',
      title: 'Dune',
      authors: const ['Frank Herbert'],
      status: status,
      pileId: Pile.defaultId,
      addedAt: DateTime.utc(2026),
      isbn: '9780441172719',
    );

    void neverAdded() => verifyNever(() => books.addBook(any()));

    blocTest<AddBookCubit, AddBookState>(
      'a search result asks first and adds nothing',
      setUp: () => owned = has(BookStatus.dong),
      build: build,
      act: (cubit) => cubit.chooseResult(_dune),
      verify: (cubit) {
        expect(cubit.state.duplicate, owned);
        expect(cubit.state.step, AddBookStep.search);
        verify(
          () => books.findDuplicate(
            isbn: '9780441172719',
            title: 'Dune',
            authors: const ['Frank Herbert'],
          ),
        ).called(1);
        neverAdded();
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'a scan asks before it looks the book up online',
      setUp: () => owned = has(BookStatus.finished),
      build: build,
      act: (cubit) => cubit.isbnScanned('9780441172719'),
      verify: (cubit) {
        expect(cubit.state.duplicate, owned);
        expect(cubit.state.lookup, IsbnLookup.idle);
        verifyNever(() => catalog.lookupIsbn(any()));
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'typing the book in asks when it is saved',
      setUp: () => owned = has(BookStatus.wish),
      build: build,
      act: (cubit) async {
        cubit
          ..enterManually()
          ..titleChanged('Dune')
          ..authorsChanged('Frank Herbert');
        await cubit.save();
      },
      verify: (cubit) {
        expect(cubit.state.duplicate, owned);
        expect(cubit.state.saveStatus, SaveStatus.idle);
        neverAdded();
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'another copy of a search result goes on to confirm and saves',
      setUp: () => owned = has(BookStatus.dong),
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        await cubit.addAnotherCopy();
        expect(cubit.state.step, AddBookStep.confirm);
        await cubit.save();
      },
      verify: (cubit) {
        expect(savedBook().isbn, '9780441172719');
        expect(cubit.state.result?.outcome, AddBookOutcome.added);
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'another copy of a scan looks it up without asking again',
      setUp: () {
        owned = has(BookStatus.dong);
        when(() => catalog.lookupIsbn(any())).thenAnswer((_) async => [_dune]);
      },
      build: build,
      act: (cubit) async {
        await cubit.isbnScanned('9780441172719');
        await cubit.addAnotherCopy();
      },
      verify: (cubit) {
        expect(cubit.state.duplicate, isNull);
        expect(cubit.state.step, AddBookStep.confirm);
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'another copy of a typed book is saved at once',
      setUp: () => owned = has(BookStatus.dong),
      build: build,
      act: (cubit) async {
        cubit
          ..enterManually()
          ..titleChanged('Dune');
        await cubit.save();
        await cubit.addAnotherCopy();
      },
      verify: (cubit) {
        expect(savedBook().title, 'Dune');
        expect(cubit.state.saveStatus, SaveStatus.saved);
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'the answer is for one book only',
      setUp: () => owned = has(BookStatus.dong),
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        await cubit.addAnotherCopy();
        cubit.backToSearch();
        await cubit.chooseResult(_dune);
      },
      verify: (cubit) => expect(cubit.state.duplicate, owned),
    );

    blocTest<AddBookCubit, AddBookState>(
      'a finished book is read again',
      setUp: () {
        owned = has(BookStatus.finished);
        when(() => books.readAgain('owned'))
            .thenAnswer((_) async => has(BookStatus.dong));
      },
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        expect(await cubit.returnDuplicateToPile(), isTrue);
      },
      verify: (cubit) => expect(cubit.state.result, (
        book: has(BookStatus.dong),
        outcome: AddBookOutcome.added,
      )),
    );

    blocTest<AddBookCubit, AddBookState>(
      'a given up book goes back to its pile',
      setUp: () {
        owned = has(BookStatus.dnf);
        when(() => books.changeStatus('owned', BookStatus.dong))
            .thenAnswer((_) async => has(BookStatus.dong));
      },
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        expect(await cubit.returnDuplicateToPile(), isTrue);
      },
      verify: (_) => verifyNever(() => books.readAgain(any())),
    );

    blocTest<AddBookCubit, AddBookState>(
      'a wanted book is bought',
      setUp: () {
        owned = has(BookStatus.wish);
        when(
          () => books.markBought(
            'owned',
            price: 350,
            purchasedAt: _today,
            targetPileId: 'work',
          ),
        ).thenAnswer((_) async => has(BookStatus.dong));
      },
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        await cubit.buyDuplicate(
          price: 350,
          purchasedAt: _today,
          pileId: 'work',
        );
      },
      verify: (cubit) =>
          expect(cubit.state.result?.outcome, AddBookOutcome.bought),
    );

    blocTest<AddBookCubit, AddBookState>(
      'a move that fails keeps asking',
      setUp: () {
        owned = has(BookStatus.finished);
        when(() => books.readAgain(any()))
            .thenThrow(const BookNotFound('owned'));
      },
      build: build,
      act: (cubit) async {
        await cubit.chooseResult(_dune);
        expect(await cubit.returnDuplicateToPile(), isFalse);
      },
      verify: (cubit) {
        expect(cubit.state.duplicate, owned);
        expect(cubit.state.saveStatus, SaveStatus.idle);
      },
    );

    blocTest<AddBookCubit, AddBookState>(
      'a check that fails does not stop the book from being added',
      setUp: () => when(
        () => books.findDuplicate(
          isbn: any(named: 'isbn'),
          title: any(named: 'title'),
          authors: any(named: 'authors'),
        ),
      ).thenThrow(Exception('locked')),
      build: build,
      act: (cubit) => cubit.chooseResult(_dune),
      verify: (cubit) => expect(cubit.state.step, AddBookStep.confirm),
    );
  });

  test('stops listening to piles when closed', () async {
    final controller = StreamController<List<Pile>>();
    when(() => piles.watchPiles()).thenAnswer((_) => controller.stream);

    await build().close();

    expect(controller.hasListener, isFalse);
  });

  group('a cover from another edition', () {
    const scanned = CatalogBook(
      googleBooksId: 'gb-print',
      title: 'ช็อปปิงลิสต์ของฆาตกร',
      authors: ['คังจีย็อง'],
      pageCount: 344,
      isbn: '9786160471515',
      language: 'th',
    );
    const ebook = CatalogBook(
      googleBooksId: 'gb-ebook',
      title: 'ช็อปปิงลิสต์ของฆาตกร',
      pageCount: 200,
      coverUrl: 'https://books.example/ebook.jpg',
      language: 'th',
    );
    late Completer<List<CatalogBook>> editions;

    setUp(() {
      editions = Completer();
      when(() => catalog.lookupIsbn(any())).thenAnswer((_) async => [scanned]);
      when(() => catalog.search(any())).thenAnswer((_) => editions.future);
    });

    test('arrives after the confirm step is open and is saved', () async {
      final cubit = build();
      await cubit.isbnScanned('9786160471515');
      expect(cubit.state.step, AddBookStep.confirm);
      expect(cubit.state.draft.borrowedCoverUrl, isNull);

      editions.complete([ebook]);
      await pumpEventQueue();
      expect(cubit.state.draft.borrowedCoverUrl, ebook.coverUrl);

      await cubit.save();
      final book = savedBook();
      expect(book.coverUrl, ebook.coverUrl);
      expect(book.googleBooksId, 'gb-print');
      expect(book.isbn, '9786160471515');
      expect(book.pageCount, 344);
    });

    test('can be removed before saving', () async {
      final cubit = build();
      await cubit.isbnScanned('9786160471515');
      editions.complete([ebook]);
      await pumpEventQueue();

      cubit.removeBorrowedCover();
      await cubit.save();

      expect(savedBook().coverUrl, isNull);
    });

    test('gives way to a photo, before and after it comes', () async {
      when(() => covers.pick(any())).thenAnswer((_) async => '/covers/a.jpg');
      final cubit = build();
      await cubit.isbnScanned('9786160471515');
      await cubit.pickCover(CoverPhotoSource.camera);
      editions.complete([ebook]);
      await pumpEventQueue();
      expect(cubit.state.draft.coverPath, '/covers/a.jpg');
      expect(cubit.state.draft.borrowedCoverUrl, isNull);

      cubit.backToSearch();
      await cubit.isbnScanned('9786160471515');
      await pumpEventQueue();
      expect(cubit.state.draft.borrowedCoverUrl, ebook.coverUrl);
      await cubit.pickCover(CoverPhotoSource.camera);
      expect(cubit.state.draft.borrowedCoverUrl, isNull);
    });

    test('is dropped when it comes for another book', () async {
      final cubit = build();
      await cubit.isbnScanned('9786160471515');
      cubit
        ..backToSearch()
        ..enterManually(title: 'Mine');

      editions.complete([ebook]);
      await pumpEventQueue();

      expect(cubit.state.draft, const BookDraft(title: 'Mine'));
    });

    test('is dropped when it comes after saving or closing', () async {
      final saved = build();
      await saved.isbnScanned('9786160471515');
      await saved.save();
      final closed = build();
      await closed.isbnScanned('9786160471515');
      await closed.close();

      editions.complete([ebook]);
      await pumpEventQueue();

      expect(saved.state.draft.borrowedCoverUrl, isNull);
      expect(closed.state.draft.borrowedCoverUrl, isNull);
    });

    test('a failed search changes nothing', () async {
      final cubit = build();
      await cubit.isbnScanned('9786160471515');
      final before = cubit.state;

      editions.completeError(const CatalogException('offline'));
      await pumpEventQueue();

      expect(cubit.state, before);
    });
  });

  group('size and spine', () {
    const measured = BookDimensions(
      heightMm: 240,
      widthMm: 165,
      thicknessMm: 30,
    );
    final volume = _dune.copyWith();
    late Completer<CatalogBook?> answer;

    setUp(() {
      answer = Completer();
      when(() => catalog.volume(any())).thenAnswer((_) => answer.future);
      when(() => books.setDimensions(any(), any()))
          .thenAnswer((_) async => _stored(const NewBook(title: 'Dune')));
    });

    CatalogBook withSize() => CatalogBook(
      googleBooksId: volume.googleBooksId,
      title: volume.title,
      dimensions: measured,
    );

    test('the confirm step opens before Google Books knows the size', () async {
      final cubit = build();
      await cubit.chooseResult(_dune);

      expect(cubit.state.step, AddBookStep.confirm);
      expect(cubit.state.draft.size.source, SizeSource.estimate);

      answer.complete(withSize());
      await pumpEventQueue();
      expect(cubit.state.draft.size.source, SizeSource.api);
      expect(cubit.state.draft.size.heightMm, 240);

      await cubit.save();
      expect(savedBook().dimensions, measured);
      verify(() => catalog.volume(any())).called(1);
    });

    test('a late answer keeps the size that was picked', () async {
      final cubit = build();
      await cubit.chooseResult(_dune);
      cubit.sizeChanged(SizeClass.pocket);

      answer.complete(withSize());
      await pumpEventQueue();

      expect(cubit.state.draft.sizeClass, SizeClass.pocket);
      expect(cubit.state.draft.size.heightMm, SizeClass.pocket.heightMm);
      expect(cubit.state.draft.size.thicknessMm, 30);
    });

    test('an answer for another book is dropped', () async {
      final cubit = build();
      await cubit.chooseResult(_dune);
      cubit
        ..backToSearch()
        ..enterManually(title: 'Mine');

      answer.complete(withSize());
      await pumpEventQueue();

      expect(cubit.state.draft.dimensions, BookDimensions.none);
    });

    test('saving first still gives the book its size later', () async {
      final cubit = build();
      await cubit.chooseResult(_dune);
      await cubit.save();
      answer.complete(withSize());
      await pumpEventQueue();

      verify(() => books.setDimensions('new-id', measured)).called(1);
    });

    test('the picked size and the photo are saved', () async {
      final cubit = build()
        ..enterManually(title: 'Mine')
        ..sizeChanged(SizeClass.b5)
        ..spinePhotoChanged('spine.png');
      await cubit.save();

      final saved = savedBook();
      expect(saved.sizeClass, SizeClass.b5);
      expect(saved.spinePhoto, 'spine.png');
    });

    test('both can be taken back before saving', () {
      final cubit = build()
        ..enterManually(title: 'Mine')
        ..sizeChanged(SizeClass.b5)
        ..spinePhotoChanged('spine.png')
        ..sizeChanged(null)
        ..spinePhotoChanged(null);

      expect(cubit.state.draft.sizeClass, isNull);
      expect(cubit.state.draft.spinePhoto, isNull);
    });
  });
}
