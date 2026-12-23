import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/drift/drift_pile_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftBookRepository repository;
  late int ticks;
  final start = DateTime.utc(2026, 1, 1, 9);

  DateTime now() => start.add(Duration(minutes: ticks++));

  setUp(() {
    ticks = 0;
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftBookRepository(
      database,
      coverFolder: '/covers',
      now: now,
    );
  });

  tearDown(() => database.close());

  Future<void> insertPile(String id) => database
      .into(database.piles)
      .insert(
        PilesCompanion.insert(id: id, name: id, sortOrder: 1, createdAt: start),
      );

  group('addBook', () {
    test('adds an unread book to the default pile', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));

      expect(book.title, 'Dune');
      expect(book.status, BookStatus.dong);
      expect(book.pileId, Pile.defaultId);
      expect(book.addedAt, start);
      expect(book.startedAt, isNull);
      expect(book.finishedAt, isNull);
      expect(await repository.getBook(book.id), book);
    });

    test('adds the book to the pile it is given', () async {
      await insertPile('work');

      final book = await repository.addBook(
        const NewBook(title: 'Clean Code', pileId: 'work'),
      );

      expect(book.pileId, 'work');
    });

    test('rejects a pile that does not exist', () async {
      await expectLater(
        repository.addBook(const NewBook(title: 'Dune', pileId: 'missing')),
        throwsA(isA<PileNotFound>().having((e) => e.id, 'id', 'missing')),
      );
      expect(await repository.countBooks(), 0);
    });

    test('gives every book its own id', () async {
      final a = await repository.addBook(const NewBook(title: 'A'));
      final b = await repository.addBook(const NewBook(title: 'B'));

      expect(a.id, isNot(b.id));
    });

    test('rejects a blank title', () async {
      expect(
        () => repository.addBook(const NewBook(title: '   ')),
        throwsArgumentError,
      );
      expect(await repository.countBooks(), 0);
    });

    test('trims the title', () async {
      final book = await repository.addBook(const NewBook(title: '  Dune '));

      expect(book.title, 'Dune');
    });

    test('stores every optional field, including Thai text', () async {
      final purchasedAt = DateTime.utc(2025, 12, 24);

      final book = await repository.addBook(
        NewBook(
          title: 'ข้างหลังภาพ',
          authors: const ['ศรีบูรพา', 'Second Author'],
          pageCount: 168,
          coverUrl: 'https://example.com/cover.jpg',
          coverPath: '/covers/1.jpg',
          isbn: '9789744463103',
          googleBooksId: 'abc123',
          pricePaid: 245.5,
          purchasedAt: purchasedAt,
          spineColor: 0xFF8A3B2E,
        ),
      );

      final stored = await repository.getBook(book.id);
      expect(stored, book);
      expect(stored!.title, 'ข้างหลังภาพ');
      expect(stored.authors, ['ศรีบูรพา', 'Second Author']);
      expect(stored.pageCount, 168);
      expect(stored.coverUrl, 'https://example.com/cover.jpg');
      expect(stored.coverPath, '/covers/1.jpg');
      expect(stored.isbn, '9789744463103');
      expect(stored.googleBooksId, 'abc123');
      expect(stored.pricePaid, 245.5);
      expect(stored.purchasedAt, purchasedAt);
      expect(stored.spineColor, 0xFF8A3B2E);
    });

    test('stores a book with no authors', () async {
      final book = await repository.addBook(const NewBook(title: 'Anon'));

      expect((await repository.getBook(book.id))!.authors, isEmpty);
    });
  });

  test('getBook returns null for an unknown id', () async {
    expect(await repository.getBook('missing'), isNull);
  });

  test('countBooks counts every book', () async {
    await repository.addBook(const NewBook(title: 'A'));
    await repository.addBook(const NewBook(title: 'B'));

    expect(await repository.countBooks(), 2);
  });

  test('booksWithStatus returns only the books in those statuses', () async {
    final dong = await repository.addBook(const NewBook(title: 'Dong'));
    final read = await repository.addBook(const NewBook(title: 'Read'));
    await repository.changeStatus(read.id, BookStatus.reading);
    await repository.addBook(
      const NewBook(title: 'Wish', pileId: Pile.defaultWishId),
    );

    expect(
      (await repository.booksWithStatus(const {BookStatus.dong}))
          .map((b) => b.id),
      [dong.id],
    );
    expect(
      (await repository.booksWithStatus(const {
        BookStatus.dong,
        BookStatus.reading,
      })).map((b) => b.id),
      unorderedEquals([dong.id, read.id]),
    );
  });

  group('watchPile', () {
    test('emits the unread books of that pile, newest first', () async {
      await insertPile('other');
      final first = await repository.addBook(const NewBook(title: 'First'));
      final second = await repository.addBook(const NewBook(title: 'Second'));
      await repository.addBook(
        const NewBook(title: 'Elsewhere', pileId: 'other'),
      );
      final third = await repository.addBook(const NewBook(title: 'Third'));

      final pile = await repository.watchPile(Pile.defaultId).first;

      expect(pile, [third, second, first]);
    });

    test('puts the longest-dong book at the bottom', () async {
      final recent = await repository.addBook(
        NewBook(title: 'Recent', purchasedAt: DateTime.utc(2025, 12)),
      );
      final oldest = await repository.addBook(
        NewBook(title: 'Oldest', purchasedAt: DateTime.utc(2023, 5)),
      );
      final undated = await repository.addBook(const NewBook(title: 'Undated'));
      final middle = await repository.addBook(
        NewBook(title: 'Middle', purchasedAt: DateTime.utc(2024, 8)),
      );

      final pile = await repository.watchPile(Pile.defaultId).first;

      expect(pile, [undated, recent, middle, oldest]);
    });

    test('a back-dated new book slots into its place, not on top', () async {
      final old = await repository.addBook(
        NewBook(title: 'Old', purchasedAt: DateTime.utc(2020)),
      );
      final newer = await repository.addBook(
        NewBook(title: 'Newer', purchasedAt: DateTime.utc(2025)),
      );
      final backDated = await repository.addBook(
        NewBook(title: 'Back-dated', purchasedAt: DateTime.utc(2022)),
      );

      final pile = await repository.watchPile(Pile.defaultId).first;

      expect(pile, [newer, backDated, old]);
    });

    test('on the same purchase date the later-added book is higher', () async {
      final bought = DateTime.utc(2025, 6);
      final first = await repository.addBook(
        NewBook(title: 'First', purchasedAt: bought),
      );
      final second = await repository.addBook(
        NewBook(title: 'Second', purchasedAt: bought),
      );

      final pile = await repository.watchPile(Pile.defaultId).first;

      expect(pile, [second, first]);
    });

    test('leaves out books that are not unread', () async {
      final unread = await repository.addBook(const NewBook(title: 'Unread'));
      final reading = await repository.addBook(const NewBook(title: 'Read'));
      await repository.changeStatus(reading.id, BookStatus.reading);

      final pile = await repository.watchPile(Pile.defaultId).first;

      expect(pile, [unread]);
    });

    test('emits again when a book is added', () async {
      final emissions = repository
          .watchPile(Pile.defaultId)
          .map((books) => books.map((b) => b.title).toList());

      final expectation = expectLater(
        emissions,
        emitsInOrder([
          isEmpty,
          ['Dune'],
        ]),
      );

      await pumpEventQueue();
      await repository.addBook(const NewBook(title: 'Dune'));
      await expectation;
    });
  });

  group('changeStatus', () {
    Future<Book> addReading(String title) async {
      final book = await repository.addBook(NewBook(title: title));
      return await repository.changeStatus(book.id, BookStatus.reading);
    }

    test('dong -> reading records when reading started', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));

      final reading = await repository.changeStatus(
        book.id,
        BookStatus.reading,
      );

      expect(reading.status, BookStatus.reading);
      expect(reading.startedAt, start.add(const Duration(minutes: 1)));
      expect(reading.finishedAt, isNull);
      expect(await repository.getBook(book.id), reading);
    });

    test('reading -> finished records when it was finished', () async {
      final book = await addReading('A');

      final finished = await repository.changeStatus(
        book.id,
        BookStatus.finished,
      );

      expect(finished.status, BookStatus.finished);
      expect(finished.startedAt, book.startedAt);
      expect(finished.finishedAt, start.add(const Duration(minutes: 2)));
    });

    test('reading -> dnf records when it was dropped', () async {
      final book = await addReading('A');

      final dropped = await repository.changeStatus(book.id, BookStatus.dnf);

      expect(dropped.status, BookStatus.dnf);
      expect(dropped.startedAt, book.startedAt);
      expect(dropped.finishedAt, start.add(const Duration(minutes: 2)));
    });

    test('reading -> dong puts the book back on the pile', () async {
      final book = await addReading('A');

      final back = await repository.changeStatus(book.id, BookStatus.dong);

      expect(back.status, BookStatus.dong);
      expect(back.startedAt, isNull);
      expect(back.finishedAt, isNull);
      expect(await repository.watchPile(Pile.defaultId).first, [back]);
    });

    test('dnf -> dong puts the book back on its own pile', () async {
      await insertPile('second');
      final added = await repository.addBook(
        const NewBook(title: 'A', pileId: 'second'),
      );
      await repository.changeStatus(added.id, BookStatus.reading);
      await repository.changeStatus(added.id, BookStatus.dnf);

      final back = await repository.changeStatus(added.id, BookStatus.dong);

      expect(back.status, BookStatus.dong);
      expect(back.pileId, 'second');
      expect(back.startedAt, isNull);
      expect(back.finishedAt, isNull);
      expect(await repository.watchPile('second').first, [back]);
    });

    test('dnf -> reading puts the book on the desk again', () async {
      final book = await addReading('A');
      await repository.changeStatus(book.id, BookStatus.dnf);

      final again = await repository.changeStatus(book.id, BookStatus.reading);

      expect(again.status, BookStatus.reading);
      expect(again.finishedAt, isNull);
      expect(await repository.watchDesk().first, [again]);
    });

    test('dnf -> reading still respects the desk limit', () async {
      final dropped = await addReading('A');
      await repository.changeStatus(dropped.id, BookStatus.dnf);
      for (final title in ['B', 'C', 'D']) {
        await addReading(title);
      }

      await expectLater(
        repository.changeStatus(dropped.id, BookStatus.reading),
        throwsA(isA<DeskFull>()),
      );
      expect((await repository.getBook(dropped.id))!.status, BookStatus.dnf);
    });

    final disallowed = [
      (BookStatus.dong, BookStatus.dong),
      (BookStatus.dong, BookStatus.finished),
      (BookStatus.dong, BookStatus.dnf),
      (BookStatus.reading, BookStatus.reading),
      (BookStatus.finished, BookStatus.dong),
      (BookStatus.finished, BookStatus.reading),
      (BookStatus.dnf, BookStatus.dnf),
      (BookStatus.dnf, BookStatus.finished),
    ];

    for (final (from, to) in disallowed) {
      test('${from.name} -> ${to.name} throws and changes nothing', () async {
        var book = await repository.addBook(const NewBook(title: 'A'));
        if (from != BookStatus.dong) {
          book = await repository.changeStatus(book.id, BookStatus.reading);
        }
        if (from == BookStatus.finished || from == BookStatus.dnf) {
          book = await repository.changeStatus(book.id, from);
        }

        await expectLater(
          repository.changeStatus(book.id, to),
          throwsA(
            isA<InvalidStatusTransition>()
                .having((e) => e.from, 'from', from)
                .having((e) => e.to, 'to', to),
          ),
        );
        expect(await repository.getBook(book.id), book);
      });
    }

    test('throws BookNotFound for an unknown id', () async {
      await expectLater(
        repository.changeStatus('missing', BookStatus.reading),
        throwsA(isA<BookNotFound>()),
      );
    });

    test('rejects a fourth book on the desk', () async {
      for (final title in ['A', 'B', 'C']) {
        await addReading(title);
      }
      final fourth = await repository.addBook(const NewBook(title: 'D'));

      await expectLater(
        repository.changeStatus(fourth.id, BookStatus.reading),
        throwsA(isA<DeskFull>()),
      );
      expect((await repository.getBook(fourth.id))!.status, BookStatus.dong);
      expect(await repository.watchDesk().first, hasLength(deskCapacity));
    });

    test('a finished book frees its desk slot', () async {
      final a = await addReading('A');
      await addReading('B');
      await addReading('C');
      await repository.changeStatus(a.id, BookStatus.finished);
      final fourth = await repository.addBook(const NewBook(title: 'D'));

      final reading = await repository.changeStatus(
        fourth.id,
        BookStatus.reading,
      );

      expect(reading.status, BookStatus.reading);
    });

    test('lets only three of four simultaneous starts through', () async {
      final books = [
        for (final title in ['A', 'B', 'C', 'D'])
          await repository.addBook(NewBook(title: title)),
      ];

      final results = await Future.wait(
        books.map(
          (book) => repository
              .changeStatus(book.id, BookStatus.reading)
              .then<Object>((book) => book, onError: (Object e) => e),
        ),
      );

      expect(results.whereType<Book>(), hasLength(deskCapacity));
      expect(results.whereType<DeskFull>(), hasLength(1));
      expect(await repository.watchDesk().first, hasLength(deskCapacity));
    });
  });

  group('dates', () {
    test('are stored and read back as UTC', () async {
      final localPurchase = DateTime(2025, 6, 1, 20, 30);

      final book = await repository.addBook(
        NewBook(title: 'A', purchasedAt: localPurchase),
      );
      final reading = await repository.changeStatus(
        book.id,
        BookStatus.reading,
      );
      final stored = (await repository.getBook(reading.id))!;

      expect(stored.addedAt.isUtc, isTrue);
      expect(stored.startedAt!.isUtc, isTrue);
      expect(stored.purchasedAt!.isUtc, isTrue);
      expect(stored.purchasedAt, localPurchase.toUtc());
    });
  });

  group('watchDesk', () {
    test('emits the books being read, oldest start first', () async {
      final a = await repository.addBook(const NewBook(title: 'A'));
      final b = await repository.addBook(const NewBook(title: 'B'));
      await repository.addBook(const NewBook(title: 'C'));
      await repository.changeStatus(b.id, BookStatus.reading);
      await repository.changeStatus(a.id, BookStatus.reading);

      final desk = await repository.watchDesk().first;

      expect(desk.map((book) => book.title), ['B', 'A']);
    });
  });

  group('watchShelf', () {
    Future<Book> leave(String title, BookStatus status) async {
      final book = await repository.addBook(NewBook(title: title));
      await repository.changeStatus(book.id, BookStatus.reading);
      return await repository.changeStatus(book.id, status);
    }

    test('emits finished and dnf books, earliest finish first', () async {
      final b = await leave('B', BookStatus.dnf);
      final a = await leave('A', BookStatus.finished);

      expect(await repository.watchShelf().first, [b, a]);
    });

    test('leaves out books that are not on the shelf', () async {
      await repository.addBook(const NewBook(title: 'Dong'));
      final reading = await repository.addBook(const NewBook(title: 'Desk'));
      await repository.changeStatus(reading.id, BookStatus.reading);

      expect(await repository.watchShelf().first, isEmpty);
    });

    test('emits again when a book is finished', () async {
      final reading = await repository.addBook(const NewBook(title: 'A'));
      await repository.changeStatus(reading.id, BookStatus.reading);
      final shelves = repository.watchShelf();

      final later = expectLater(
        shelves.map((books) => books.map((b) => b.title)),
        emitsInOrder([
          isEmpty,
          ['A'],
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await repository.changeStatus(reading.id, BookStatus.finished);
      await later;
    });
  });

  group('size and spine photo', () {
    test('are stored when the book is added', () async {
      const measured = BookDimensions(
        heightMm: 240,
        widthMm: 165,
        thicknessMm: 30,
      );
      final book = await repository.addBook(
        const NewBook(
          title: 'Dune',
          dimensions: measured,
          sizeClass: SizeClass.b5,
          spinePhoto: 'spine.png',
        ),
      );

      final stored = (await repository.getBook(book.id))!;
      expect(stored.dimensions, measured);
      expect(stored.sizeClass, SizeClass.b5);
      expect(stored.spinePhoto, 'spine.png');
    });

    test('cover photos of every book are listed', () async {
      await repository.addBook(const NewBook(title: 'Dune'));
      await repository.addBook(
        const NewBook(title: 'Zine', coverPath: '/docs/covers/a.jpg'),
      );

      expect(await repository.coverPhotos(), {'a.jpg'});
    });

    test('a cover photo follows the app folder when it moves', () async {
      final added = await repository.addBook(
        const NewBook(title: 'Zine', coverPath: '/covers/a.jpg'),
      );
      final old = await repository.addBook(const NewBook(title: 'Old'));
      await (database.update(database.books)..where((b) => b.id.equals(old.id)))
          .write(const BooksCompanion(coverPath: Value('/covers/b.jpg')));
      final plain = await repository.addBook(const NewBook(title: 'Plain'));

      final moved = DriftBookRepository(database, coverFolder: '/new/covers');

      expect((await moved.getBook(added.id))!.coverPath, '/new/covers/a.jpg');
      expect((await moved.getBook(old.id))!.coverPath, '/new/covers/b.jpg');
      expect((await moved.getBook(plain.id))!.coverPath, isNull);
    });

    test('can be set and cleared later', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));

      await repository.setDimensions(
        book.id,
        const BookDimensions(heightMm: 200),
      );
      await repository.setSizeClass(book.id, SizeClass.pocket);
      await repository.setSpinePhoto(book.id, 'a.png');
      expect(await repository.spinePhotos(), {'a.png'});

      await repository.setSizeClass(book.id, null);
      final cleared = await repository.setSpinePhoto(book.id, null);

      expect(cleared.dimensions.heightMm, 200);
      expect(cleared.sizeClass, isNull);
      expect(cleared.spinePhoto, isNull);
      expect(await repository.spinePhotos(), isEmpty);
    });
  });

  group('setSpineColor', () {
    test('caches the spine color on the book', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));

      final colored = await repository.setSpineColor(book.id, 0xFF3F4A6B);

      expect(colored.spineColor, 0xFF3F4A6B);
      expect((await repository.getBook(book.id))!.spineColor, 0xFF3F4A6B);
    });

    test('leaves every other field alone', () async {
      final book = await repository.addBook(
        const NewBook(
          title: 'Dune',
          authors: ['Frank Herbert'],
          pageCount: 412,
        ),
      );

      final colored = await repository.setSpineColor(book.id, 0xFF7FB39A);

      expect(colored.title, book.title);
      expect(colored.authors, book.authors);
      expect(colored.pageCount, book.pageCount);
      expect(colored.status, book.status);
      expect(colored.addedAt, book.addedAt);
    });

    test('shows up in the pile stream', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));
      await repository.setSpineColor(book.id, 0xFFC0623E);

      final pile = await repository.watchPile(Pile.defaultId).first;

      expect(pile.single.spineColor, 0xFFC0623E);
    });

    test('rejects a book that does not exist', () async {
      await expectLater(
        repository.setSpineColor('missing', 0xFF000000),
        throwsA(isA<BookNotFound>().having((e) => e.id, 'id', 'missing')),
      );
    });
  });

  group('watchBook', () {
    test('emits the book and every change to it', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));
      final updates = repository.watchBook(book.id);

      final seen = expectLater(
        updates.map((b) => b?.status),
        emitsInOrder([BookStatus.dong, BookStatus.reading]),
      );
      await pumpEventQueue();
      await repository.changeStatus(book.id, BookStatus.reading);

      await seen;
    });

    test('emits null for an unknown id', () async {
      expect(await repository.watchBook('missing').first, isNull);
    });
  });

  group('rate', () {
    late Book book;

    setUp(() async {
      book = await repository.addBook(const NewBook(title: 'Dune'));
    });

    test('stores a rating from 1 to 5', () async {
      for (final rating in [minRating, 3, maxRating]) {
        expect((await repository.rate(book.id, rating)).rating, rating);
      }
      expect((await repository.getBook(book.id))!.rating, maxRating);
    });

    test('clears the rating with null', () async {
      await repository.rate(book.id, 4);

      expect((await repository.rate(book.id, null)).rating, isNull);
    });

    test('rejects a rating outside 1 to 5 and keeps the old one', () async {
      await repository.rate(book.id, 2);

      expect(() => repository.rate(book.id, 0), throwsRangeError);
      expect(() => repository.rate(book.id, 6), throwsRangeError);
      expect((await repository.getBook(book.id))!.rating, 2);
    });

    test('rejects a book that does not exist', () async {
      await expectLater(
        repository.rate('missing', 3),
        throwsA(isA<BookNotFound>()),
      );
    });
  });

  group('saveNotes', () {
    late Book book;

    setUp(() async {
      book = await repository.addBook(const NewBook(title: 'Dune'));
    });

    test('stores trimmed notes, including Thai text', () async {
      final saved = await repository.saveNotes(book.id, '  อ่านสนุกมาก  ');

      expect(saved.notes, 'อ่านสนุกมาก');
      expect((await repository.getBook(book.id))!.notes, 'อ่านสนุกมาก');
    });

    test('blank notes are cleared', () async {
      await repository.saveNotes(book.id, 'Good');

      expect((await repository.saveNotes(book.id, '   ')).notes, isNull);
      expect((await repository.saveNotes(book.id, null)).notes, isNull);
    });

    test('rejects a book that does not exist', () async {
      await expectLater(
        repository.saveNotes('missing', 'x'),
        throwsA(isA<BookNotFound>()),
      );
    });
  });

  Future<Book> addWish(String title) =>
      repository.addBook(NewBook(title: title, pileId: Pile.defaultWishId));

  Future<void> setOrderMode(String pileId, PileOrderMode mode) =>
      (database.update(database.piles)..where((p) => p.id.equals(pileId)))
          .write(PilesCompanion(orderMode: Value(mode)));

  Future<void> keepOrderAsCustom() async => await DriftPileRepository(database)
      .reorder(Pile.defaultId, [
        for (final book in await repository.watchPile(Pile.defaultId).first)
          book.id,
      ]);

  Future<void> scatter(String pileId, String bookId) => database
      .into(database.pileScatter)
      .insert(
        PileScatterCompanion.insert(
          pileId: pileId,
          bookId: bookId,
          x: 1,
          y: 2,
          angle: 0.5,
        ),
      );

  Future<List<String>> scatteredBookIds() async => [
    for (final row in await database.select(database.pileScatter).get())
      row.bookId,
  ];

  group('wish pile', () {
    test('a book added to a wish pile is a wish', () async {
      final wish = await addWish('Someday');

      expect(wish.status, BookStatus.wish);
      expect(wish.pileId, Pile.defaultWishId);
    });

    test('a wish has no price or purchase date yet', () async {
      final wish = await repository.addBook(
        NewBook(
          title: 'Someday',
          pileId: Pile.defaultWishId,
          pricePaid: 300,
          purchasedAt: DateTime.utc(2025),
        ),
      );

      expect(wish.pricePaid, isNull);
      expect(wish.purchasedAt, isNull);
    });

    test('watchPile stacks the wishes of a wish pile', () async {
      final first = await addWish('First');
      final second = await addWish('Second');
      await repository.addBook(const NewBook(title: 'Bought'));

      final pile = await repository.watchPile(Pile.defaultWishId).first;

      expect(pile, [second, first]);
    });

    final neverFromWish = [
      BookStatus.wish,
      BookStatus.reading,
      BookStatus.finished,
      BookStatus.dnf,
    ];

    for (final to in neverFromWish) {
      test('wish -> ${to.name} throws and changes nothing', () async {
        final wish = await addWish('Someday');

        await expectLater(
          repository.changeStatus(wish.id, to),
          throwsA(
            isA<InvalidStatusTransition>()
                .having((e) => e.from, 'from', BookStatus.wish)
                .having((e) => e.to, 'to', to),
          ),
        );
        expect(await repository.getBook(wish.id), wish);
        expect(await repository.watchDesk().first, isEmpty);
      });
    }

    test('nothing turns back into a wish', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));
      final reading = await repository.changeStatus(
        book.id,
        BookStatus.reading,
      );

      for (final from in [book, reading]) {
        await expectLater(
          repository.changeStatus(from.id, BookStatus.wish),
          throwsA(isA<InvalidStatusTransition>()),
        );
      }
    });
  });

  group('markBought', () {
    test('moves the wish to the default dong pile', () async {
      final wish = await addWish('Someday');

      final bought = await repository.markBought(wish.id);

      expect(bought.status, BookStatus.dong);
      expect(bought.pileId, Pile.defaultId);
      expect(bought.addedAt, wish.addedAt);
      expect(await repository.watchPile(Pile.defaultWishId).first, isEmpty);
      expect(await repository.watchPile(Pile.defaultId).first, [bought]);
    });

    test('starts the dong age now unless a date is given', () async {
      final wish = await addWish('Someday');

      final bought = await repository.markBought(wish.id);

      expect(bought.purchasedAt, start.add(const Duration(minutes: 1)));
      expect(bought.dongSince, bought.purchasedAt);
    });

    test('stores the price, purchase date and target pile', () async {
      await insertPile('work');
      final wish = await addWish('Someday');
      final when = DateTime.utc(2026, 6, 7);

      final bought = await repository.markBought(
        wish.id,
        price: 289,
        purchasedAt: when,
        targetPileId: 'work',
      );

      expect(bought.pricePaid, 289);
      expect(bought.purchasedAt, when);
      expect(bought.pileId, 'work');
    });

    test('changeStatus wish -> dong buys it with the defaults', () async {
      final wish = await addWish('Someday');

      final bought = await repository.changeStatus(wish.id, BookStatus.dong);

      expect(bought.status, BookStatus.dong);
      expect(bought.pileId, Pile.defaultId);
      expect(bought.purchasedAt, isNotNull);
    });

    test('rejects a book that is not a wish', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));

      await expectLater(
        repository.markBought(book.id),
        throwsA(
          isA<InvalidStatusTransition>()
              .having((e) => e.from, 'from', BookStatus.dong)
              .having((e) => e.to, 'to', BookStatus.dong),
        ),
      );
    });

    test('rejects a wish pile as the target', () async {
      final wish = await addWish('Someday');

      await expectLater(
        repository.markBought(wish.id, targetPileId: Pile.defaultWishId),
        throwsA(isA<WrongPileKind>()),
      );
      expect(await repository.getBook(wish.id), wish);
    });

    test('rejects a target pile that does not exist', () async {
      final wish = await addWish('Someday');

      await expectLater(
        repository.markBought(wish.id, targetPileId: 'missing'),
        throwsA(isA<PileNotFound>()),
      );
    });

    test('rejects a book that does not exist', () async {
      await expectLater(
        repository.markBought('missing'),
        throwsA(isA<BookNotFound>()),
      );
    });

    test('forgets where the wish lay in a scattered pile', () async {
      final wish = await addWish('Someday');
      await scatter(Pile.defaultWishId, wish.id);

      await repository.markBought(wish.id);

      expect(await scatteredBookIds(), isEmpty);
    });
  });

  group('deleteWish', () {
    test('removes the wish and its scatter position', () async {
      final wish = await addWish('Someday');
      await scatter(Pile.defaultWishId, wish.id);

      await repository.deleteWish(wish.id);

      expect(await repository.getBook(wish.id), isNull);
      expect(await scatteredBookIds(), isEmpty);
    });

    test('refuses to delete a book that is not a wish', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));

      await expectLater(
        repository.deleteWish(book.id),
        throwsA(
          isA<NotAWish>().having((e) => e.status, 'status', BookStatus.dong),
        ),
      );
      expect(await repository.getBook(book.id), book);
    });

    test('rejects a book that does not exist', () async {
      await expectLater(
        repository.deleteWish('missing'),
        throwsA(isA<BookNotFound>()),
      );
    });
  });

  group('moveToPile', () {
    test('moves a book to another pile of the same kind', () async {
      await insertPile('work');
      final book = await repository.addBook(const NewBook(title: 'A'));

      final moved = await repository.moveToPile(book.id, 'work');

      expect(moved.pileId, 'work');
      expect(moved.status, BookStatus.dong);
      expect(moved.dongSince, book.dongSince);
      expect(await repository.watchPile(Pile.defaultId).first, isEmpty);
      expect(await repository.watchPile('work').first, [moved]);
    });

    test('lands on top of a pile in custom order', () async {
      await insertPile('work');
      final book = await repository.addBook(const NewBook(title: 'A'));
      await setOrderMode('work', PileOrderMode.custom);

      final moved = await repository.moveToPile(book.id, 'work');

      expect(moved.sortOrder, isNotNull);
    });

    test('forgets where the book lay in a scattered pile', () async {
      await insertPile('work');
      final book = await repository.addBook(const NewBook(title: 'A'));
      await scatter(Pile.defaultId, book.id);

      await repository.moveToPile(book.id, 'work');

      expect(await scatteredBookIds(), isEmpty);
    });

    test('moving to the pile it is in changes nothing', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));

      expect(await repository.moveToPile(book.id, Pile.defaultId), book);
    });

    test('rejects a pile of the other kind', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));
      final wish = await addWish('Someday');

      await expectLater(
        repository.moveToPile(book.id, Pile.defaultWishId),
        throwsA(isA<WrongPileKind>()),
      );
      await expectLater(
        repository.moveToPile(wish.id, Pile.defaultId),
        throwsA(isA<WrongPileKind>()),
      );
      expect(await repository.getBook(book.id), book);
    });

    test('rejects a missing book or pile', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));

      await expectLater(
        repository.moveToPile('missing', Pile.defaultId),
        throwsA(isA<BookNotFound>()),
      );
      await expectLater(
        repository.moveToPile(book.id, 'missing'),
        throwsA(isA<PileNotFound>()),
      );
    });
  });

  group('watchCoverUrls', () {
    test('lists each cover address once and follows deletes', () async {
      const a = 'https://covers.example/a.jpg';
      const b = 'https://covers.example/b.jpg';
      await repository.addBook(const NewBook(title: 'A', coverUrl: a));
      await repository.addBook(const NewBook(title: 'A again', coverUrl: a));
      await repository.addBook(const NewBook(title: 'No cover'));
      final wish = await repository.addBook(
        const NewBook(title: 'B', coverUrl: b, pileId: Pile.defaultWishId),
      );

      expect(await repository.watchCoverUrls().first, {a, b});

      await repository.deleteWish(wish.id);

      expect(await repository.watchCoverUrls().first, {a});
    });
  });

  group('placement', () {
    test('in default order a new book has no sortOrder', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));

      expect(book.sortOrder, isNull);
    });

    test('in custom order a new book lands on top', () async {
      final old = await repository.addBook(
        NewBook(title: 'Old', purchasedAt: DateTime.utc(2020)),
      );
      await keepOrderAsCustom();

      final backdated = await repository.addBook(
        NewBook(title: 'Backdated', purchasedAt: DateTime.utc(2010)),
      );
      final next = await repository.addBook(const NewBook(title: 'Next'));

      expect(old.sortOrder, isNull);
      expect(backdated.sortOrder, 1);
      expect(next.sortOrder, 2);
      expect(
        (await repository.watchPile(Pile.defaultId).first).map((b) => b.id),
        [next.id, backdated.id, old.id],
      );
    });

    test('in default order a back-dated book still sinks', () async {
      final old = await repository.addBook(
        NewBook(title: 'Old', purchasedAt: DateTime.utc(2020)),
      );
      final backdated = await repository.addBook(
        NewBook(title: 'Backdated', purchasedAt: DateTime.utc(2010)),
      );

      expect(
        (await repository.watchPile(Pile.defaultId).first).map((b) => b.id),
        [old.id, backdated.id],
      );
    });

    test(
      'a book put back from the desk lands on top in custom order',
      () async {
        final a = await repository.addBook(const NewBook(title: 'A'));
        final b = await repository.addBook(const NewBook(title: 'B'));
        await keepOrderAsCustom();
        await repository.changeStatus(a.id, BookStatus.reading);
        await repository.changeStatus(b.id, BookStatus.reading);
        final c = await repository.addBook(const NewBook(title: 'C'));

        final back = await repository.changeStatus(a.id, BookStatus.dong);

        expect(back.sortOrder, greaterThan(c.sortOrder!));
        expect(
          (await repository.watchPile(Pile.defaultId).first).map((b) => b.id),
          [a.id, c.id],
        );
      },
    );

    test('a book put back in default order has no sortOrder', () async {
      final a = await repository.addBook(const NewBook(title: 'A'));
      await keepOrderAsCustom();
      await repository.changeStatus(a.id, BookStatus.reading);
      await setOrderMode(Pile.defaultId, PileOrderMode.defaultOrder);

      final back = await repository.changeStatus(a.id, BookStatus.dong);

      expect(back.sortOrder, isNull);
    });

    test('a bought wish lands on top of a custom pile', () async {
      final a = await repository.addBook(const NewBook(title: 'A'));
      await keepOrderAsCustom();
      final b = await repository.addBook(const NewBook(title: 'B'));
      final wish = await addWish('Someday');

      final bought = await repository.markBought(
        wish.id,
        purchasedAt: DateTime.utc(2001),
      );

      expect(
        (await repository.watchPile(Pile.defaultId).first).map((b) => b.id),
        [bought.id, b.id, a.id],
      );
    });

    test('a book leaving for the desk forgets its scatter position', () async {
      final book = await repository.addBook(const NewBook(title: 'A'));
      await scatter(Pile.defaultId, book.id);

      await repository.changeStatus(book.id, BookStatus.reading);

      expect(await scatteredBookIds(), isEmpty);
    });
  });

  test('watchLibrary fires when a book changes', () async {
    final changes = repository.watchLibrary();
    final next = expectLater(changes, emits(anything));

    await repository.addBook(const NewBook(title: 'Dune'));

    await next;
  });

  Future<Book> finished(NewBook book) async {
    final added = await repository.addBook(book);
    await repository.changeStatus(added.id, BookStatus.reading);
    return await repository.changeStatus(added.id, BookStatus.finished);
  }

  group('findDuplicate', () {
    const isbn13 = '9780441172719';
    const isbn10 = '0441172717';

    test('an ISBN-10 and its ISBN-13 are the same book', () async {
      final typed = await repository.addBook(
        const NewBook(title: 'Dune', isbn: '0-441-17271-7'),
      );

      expect(typed.isbn, isbn13);
      expect(await repository.findDuplicate(isbn: isbn13), typed);
      expect(await repository.findDuplicate(isbn: isbn10), typed);
    });

    test('finds the book in every place it can be', () async {
      final wish = await repository.addBook(
        const NewBook(title: 'Dune', isbn: isbn13, pileId: Pile.defaultWishId),
      );
      Future<BookStatus?> found() async =>
          (await repository.findDuplicate(isbn: isbn13))?.status;

      expect(await found(), BookStatus.wish);
      await repository.markBought(wish.id);
      expect(await found(), BookStatus.dong);
      await repository.changeStatus(wish.id, BookStatus.reading);
      expect(await found(), BookStatus.reading);
      await repository.changeStatus(wish.id, BookStatus.finished);
      expect(await found(), BookStatus.finished);
    });

    test('a copy still waiting comes before a finished one', () async {
      await finished(const NewBook(title: 'Dune', isbn: isbn13));
      final second = await repository.addBook(
        const NewBook(title: 'Dune', isbn: isbn13),
      );

      expect(await repository.findDuplicate(isbn: isbn13), second);
    });

    test('without an ISBN the title and author decide', () async {
      final book = await repository.addBook(
        const NewBook(
          title: 'Project Hail Mary',
          authors: ['Andy Weir'],
          isbn: isbn13,
        ),
      );
      Future<Book?> find(String title, List<String> authors, {String? isbn}) =>
          repository.findDuplicate(isbn: isbn, title: title, authors: authors);

      expect(await find(' project hail-mary ', ['ANDY WEIR']), book);
      expect(await find('Project Hail Mary', []), book);
      expect(await find('Project Hail Mary', ['Someone Else']), isNull);
      expect(await find('Artemis', ['Andy Weir']), isNull);
    });

    test('two different ISBNs are two editions', () async {
      await repository.addBook(
        const NewBook(title: 'Dune', authors: ['F'], isbn: isbn13),
      );

      expect(
        await repository.findDuplicate(
          isbn: '9780593099322',
          title: 'Dune',
          authors: ['F'],
        ),
        isNull,
      );
    });

    test('an ISBN still matches a typed book that has none', () async {
      final typed = await repository.addBook(
        const NewBook(title: 'Dune', authors: ['Frank Herbert']),
      );

      expect(
        await repository.findDuplicate(
          isbn: isbn13,
          title: 'Dune',
          authors: ['Frank Herbert'],
        ),
        typed,
      );
    });

    test('Thai tone marks and vowels tell titles apart', () async {
      final near = await repository.addBook(const NewBook(title: 'ใกล้'));

      expect(await repository.findDuplicate(title: 'ไกล'), isNull);
      expect(await repository.findDuplicate(title: 'ใกล'), isNull);
      expect(await repository.findDuplicate(title: ' ใกล้ '), near);
    });

    group('Thai sara am stored as one character or two', () {
      const spellings = {
        'without a tone mark': ['ค\u0E33สาป', 'ค\u0E4D\u0E32สาป'],
        'with a tone mark': [
          'น\u0E49\u0E33',
          'น\u0E49\u0E4D\u0E32',
          'น\u0E4D\u0E49\u0E32',
        ],
      };

      for (final MapEntry(key: name, value: forms) in spellings.entries) {
        for (final saved in forms) {
          test('$name, saved as ${saved.runes.toList()}', () async {
            final book = await repository.addBook(
              NewBook(title: saved, authors: [saved]),
            );

            expect(book.title, saved);
            for (final typed in forms) {
              expect(
                await repository.findDuplicate(title: typed, authors: [typed]),
                book,
              );
            }
          });
        }
      }

      test('still tells it apart from the plain long vowel', () async {
        await repository.addBook(const NewBook(title: 'ค\u0E33'));

        expect(await repository.findDuplicate(title: 'ค\u0E32'), isNull);
        expect(await repository.findDuplicate(title: 'ค\u0E49\u0E33'), isNull);
      });
    });

    test('two copies of the same ISBN are two rows', () async {
      await repository.addBook(const NewBook(title: 'Dune', isbn: isbn13));
      await repository.addBook(const NewBook(title: 'Dune', isbn: isbn13));

      expect(await repository.countBooks(), 2);
    });
  });

  group('readAgain', () {
    test('the same book goes back to the main pile, read once', () async {
      await insertPile('work');
      final done = await finished(const NewBook(title: 'Dune', pileId: 'work'));
      await repository.rate(done.id, 5);

      final again = await repository.readAgain(done.id);

      expect(again.id, done.id);
      expect(again.status, BookStatus.dong);
      expect(again.pileId, Pile.defaultId);
      expect(again.startedAt, isNull);
      expect(again.finishedAt, isNull);
      expect(again.rating, 5);
      expect(again.timesRead, 1);
      expect(again.pastReads.single.startedAt, done.startedAt);
      expect(again.pastReads.single.finishedAt, done.finishedAt);
      expect(await repository.countBooks(), 1);
    });

    test('finishing it again counts as a second read', () async {
      final done = await finished(const NewBook(title: 'Dune'));
      expect(done.timesRead, 1);
      await repository.readAgain(done.id);
      await repository.changeStatus(done.id, BookStatus.reading);

      final twice = await repository.changeStatus(done.id, BookStatus.finished);

      expect(twice.timesRead, 2);
      expect(await repository.getBook(done.id), twice);
    });

    test('its dong age starts over, so it lands on top', () async {
      final old = await finished(
        NewBook(title: 'Old', purchasedAt: DateTime.utc(2001)),
      );
      final other = await repository.addBook(const NewBook(title: 'Other'));

      final again = await repository.readAgain(old.id);

      expect(again.purchasedAt, DateTime.utc(2001));
      expect(again.dongSince, again.pastReads.single.returnedAt);
      expect(
        (await repository.watchPile(Pile.defaultId).first).map((b) => b.id),
        [old.id, other.id],
      );
    });

    test('only a finished book can be read again', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));

      await expectLater(
        repository.readAgain(book.id),
        throwsA(isA<InvalidStatusTransition>()),
      );
      await expectLater(
        repository.readAgain('missing'),
        throwsA(isA<BookNotFound>()),
      );
    });
  });

  group('undoAdd', () {
    test('removes a book that was only just added', () async {
      final unread = await repository.addBook(const NewBook(title: 'Dune'));
      final wish = await repository.addBook(
        const NewBook(title: 'Emma', pileId: Pile.defaultWishId),
      );

      await repository.undoAdd(unread.id);
      await repository.undoAdd(wish.id);

      expect(await repository.countBooks(), 0);
    });

    test('keeps a book that was started', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));
      await repository.changeStatus(book.id, BookStatus.reading);

      await expectLater(
        repository.undoAdd(book.id),
        throwsA(isA<AddNotUndoable>()),
      );
      expect(await repository.countBooks(), 1);
    });

    test('keeps a book that came back for another read', () async {
      final book = await repository.addBook(const NewBook(title: 'Dune'));
      await repository.changeStatus(book.id, BookStatus.reading);
      await repository.changeStatus(book.id, BookStatus.finished);
      await repository.readAgain(book.id);

      await expectLater(
        repository.undoAdd(book.id),
        throwsA(isA<AddNotUndoable>()),
      );
    });
  });

  test('a book keeps the categories it was added with', () async {
    final book = await repository.addBook(
      const NewBook(title: 'Dune', categories: ['Fiction', 'Science fiction']),
    );

    expect((await repository.getBook(book.id))?.categories, [
      'Fiction',
      'Science fiction',
    ]);
  });

  group('watchUnread', () {
    Future<Set<String>> titles({DateTime? at}) async => {
      for (final book in await repository.watchUnread(at: at).first) book.title,
    };

    Future<DateTime> later() async => now();

    test('is every unread book, whichever pile it lies in', () async {
      await insertPile('trip');
      await repository.addBook(const NewBook(title: 'Main'));
      await repository.addBook(const NewBook(title: 'Trip', pileId: 'trip'));
      await repository.addBook(
        const NewBook(title: 'Wish', pileId: Pile.defaultWishId),
      );
      final read = await repository.addBook(const NewBook(title: 'Read'));
      await repository.changeStatus(read.id, BookStatus.reading);

      expect(await titles(), {'Main', 'Trip'});
    });

    test('goes back to a moment, whatever happened since', () async {
      final finished = await repository.addBook(
        const NewBook(title: 'Finished since'),
      );
      final read = await repository.addBook(const NewBook(title: 'Read since'));
      final returned = await repository.addBook(
        const NewBook(title: 'Was on the desk'),
      );
      await repository.changeStatus(returned.id, BookStatus.reading);
      final wish = await repository.addBook(
        const NewBook(title: 'Was a wish', pileId: Pile.defaultWishId),
      );
      final again = await repository.addBook(const NewBook(title: 'Again'));
      await repository.changeStatus(again.id, BookStatus.reading);
      await repository.changeStatus(again.id, BookStatus.finished);
      final moment = await later();

      await repository.changeStatus(read.id, BookStatus.reading);
      await repository.changeStatus(read.id, BookStatus.finished);
      await repository.changeStatus(finished.id, BookStatus.reading);
      await repository.changeStatus(finished.id, BookStatus.finished);
      await repository.readAgain(finished.id);
      await repository.changeStatus(finished.id, BookStatus.reading);
      await repository.changeStatus(returned.id, BookStatus.dong);
      await repository.markBought(wish.id, purchasedAt: DateTime.utc(2020));
      await repository.readAgain(again.id);
      await repository.addBook(
        NewBook(title: 'Bought long ago', purchasedAt: DateTime.utc(2020)),
      );

      expect(await titles(at: moment), {'Finished since', 'Read since'});
      expect(await titles(), {
        'Was on the desk',
        'Was a wish',
        'Again',
        'Bought long ago',
      });
    });

    test('is what the header counts when there is one pile', () async {
      for (var i = 0; i < 55; i++) {
        await repository.addBook(NewBook(title: '$i', pageCount: 100 + i));
      }
      final header = await repository.watchPile(Pile.defaultId).first;
      final unread = await repository.watchUnread().first;

      expect({for (final book in unread) book}, {...header});
    });

    test('a book taken back was never in the pile', () async {
      final book = await repository.addBook(const NewBook(title: 'Oops'));
      final moment = await later();
      await repository.undoAdd(book.id);

      expect(await titles(at: moment), isEmpty);
    });
  });
}
