import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/local_edits.dart';
import 'package:book_shelved/core/data/drift/pile_queries.dart';
import 'package:book_shelved/core/data/isbn.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/same_book.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:drift/drift.dart';

class DriftBookRepository implements BookRepository {
  new(this._database, {this._coverFolder = 'covers', DateTime Function()? now})
    : _now = now ?? (() => DateTime.now().toUtc());

  final AppDatabase _database;
  final String _coverFolder;
  final DateTime Function() _now;

  $BooksTable get _books => _database.books;

  @override
  Stream<List<Book>> watchPile(String pileId) {
    final piles = _database.piles;
    final mode = piles.orderMode;
    final query =
        _database.select(_books).join([
            innerJoin(piles, piles.id.equals(pileId), useColumns: false),
          ])
          ..addColumns([mode])
          ..where(_database.stackedIn(pileId));
    return query.watch().map((rows) {
      if (rows.isEmpty) return <Book>[];
      final order = switch (rows.first.readWithConverter(mode)!) {
        PileOrderMode.defaultOrder => Book.byDongAgeNewestFirst,
        PileOrderMode.custom => Book.byCustomOrderTopFirst,
      };
      return [
        for (final row in rows)
          _toBook(row.readTable(_books).copyWith(pileId: pileId)),
      ]..sort(order);
    });
  }

  @override
  Stream<List<Book>> watchDesk() {
    final query = _database.liveBooks(
      where: _books.status.equalsValue(BookStatus.reading),
      orderBy: [OrderingTerm.asc(_books.startedAt)],
    );
    return query.watch().map(_toBooks);
  }

  @override
  Stream<List<Book>> watchShelf() {
    final query = _database.liveBooks(
      where: _books.status.isInValues(const [
        BookStatus.finished,
        BookStatus.dnf,
      ]),
      orderBy: [
        OrderingTerm.asc(_books.finishedAt),
        OrderingTerm.asc(_books.id),
      ],
    );
    return query.watch().map(_toBooks);
  }

  @override
  Stream<void> watchLibrary() =>
      _database.tableUpdates(TableUpdateQuery.onTable(_books)).map((_) {});

  @override
  Stream<List<Book>> watchUnread({DateTime? at}) => _database
      .liveBooks(
        where: at == null
            ? _books.status.equalsValue(BookStatus.dong)
            : _books.addedAt.isSmallerOrEqualValue(at) &
                  _statusAt(at).equals(BookStatus.dong.name),
      )
      .watch()
      .map(_toBooks);

  Expression<String> _statusAt(DateTime at) {
    final events = _database.statusEvents;
    final next = _database.selectOnly(events)
      ..addColumns([events.fromStatus])
      ..where(
        events.bookId.equalsExp(_books.id) & events.at.isBiggerThanValue(at),
      )
      ..orderBy([OrderingTerm.asc(events.at), OrderingTerm.asc(events.id)])
      ..limit(1);
    return coalesce([subqueryExpression(next), _books.status]);
  }

  @override
  Stream<Set<String>> watchCoverUrls() {
    final url = _books.coverUrl;
    final query = _database.selectOnly(_books, distinct: true)
      ..addColumns([url])
      ..where(url.isNotNull() & _database.isLiveBook);
    return query.watch().map(
      (rows) => {for (final row in rows) row.read(url)!},
    );
  }

  @override
  Future<Book?> getBook(String id) async {
    final row = await _findRow(id);
    return row == null ? null : _toBook(row);
  }

  @override
  Future<Book?> findDuplicate({
    String? isbn,
    String? title,
    List<String> authors = const [],
  }) async {
    final wanted = normalizeIsbn(isbn);
    final query = _database.liveBooks(
      where: wanted == null
          ? null
          : _books.isbn.equals(wanted) | _books.isbn.isNull(),
    );
    final candidates = _toBooks(await query.get());
    final same = [
      for (final book in candidates)
        if (wanted != null && book.isbn == wanted) book,
    ];
    if (same.isEmpty && title != null) {
      same.addAll(
        candidates.where((book) => SameBook.titled(book, title, authors)),
      );
    }
    return (same..sort(SameBook.byRelevance)).firstOrNull;
  }

  @override
  Future<Book> addBook(NewBook book) async {
    final title = book.title.trim();
    if (title.isEmpty) {
      throw ArgumentError.value(book.title, 'title', 'must not be blank');
    }
    final id = newId();
    final now = _now();
    final pileId = book.pileId ?? Pile.defaultId;
    return await _database.transaction(() async {
      final pile = await _database.findPile(pileId);
      if (pile == null) throw PileNotFound(pileId);
      final bought = pile.kind == PileKind.dong;
      final status = bought ? BookStatus.dong : BookStatus.wish;
      await _database
          .into(_books)
          .insert(
            BooksCompanion.insert(
              id: id,
              title: title,
              authors: book.authors,
              status: status,
              pileId: pileId,
              addedAt: now,
              updatedAt: Value(now.millisecondsSinceEpoch),
              pageCount: Value(book.pageCount),
              coverUrl: Value(book.coverUrl),
              coverPath: Value(_fileNameOf(book.coverPath)),
              isbn: Value(normalizeIsbn(book.isbn)),
              googleBooksId: Value(book.googleBooksId),
              pricePaid: Value(bought ? book.pricePaid : null),
              purchasedAt: Value(bought ? book.purchasedAt?.toUtc() : null),
              spineColor: Value(book.spineColor),
              categories: Value(book.categories),
              heightMm: Value(book.dimensions.heightMm),
              widthMm: Value(book.dimensions.widthMm),
              thicknessMm: Value(book.dimensions.thicknessMm),
              sizeClass: Value(book.sizeClass),
              spinePhoto: Value(book.spinePhoto),
              sortOrder: Value(await _placementIn(pile)),
            ),
          );
      await _database.recordStatus(id, from: null, to: status, at: now);
      return (await getBook(id))!;
    });
  }

  @override
  Future<Book> moveToPile(String bookId, String pileId) {
    return _database.transaction(() async {
      final row = await _findRow(bookId);
      if (row == null) throw BookNotFound(bookId);
      if (row.pileId == pileId) return (await getBook(bookId))!;
      final pile = await _database.findPile(pileId);
      if (pile == null) throw PileNotFound(pileId);
      final kind = row.status == BookStatus.wish
          ? PileKind.wish
          : PileKind.dong;
      if (pile.kind != kind) throw WrongPileKind(pileId, kind);
      await _database.deleteScatterOfBook(bookId);
      await _write(
        bookId,
        BooksCompanion(
          pileId: Value(pileId),
          sortOrder: Value(await _placementIn(pile)),
        ),
        _now(),
      );
      return (await getBook(bookId))!;
    });
  }

  Future<int?> _placementIn(PileRow pile) async => switch (pile.orderMode) {
    PileOrderMode.defaultOrder => null,
    PileOrderMode.custom => await _database.nextTopSortOrder(pile.id),
  };

  @override
  Future<Book> changeStatus(String bookId, BookStatus status) {
    return _database.transaction(() async {
      final row = await _findRow(bookId);
      if (row == null) throw BookNotFound(bookId);
      if (!row.status.canTransitionTo(status)) {
        throw InvalidStatusTransition(row.status, status);
      }
      if (row.status == BookStatus.wish) return await _markBought(row);
      if (status == BookStatus.reading &&
          await _countWithStatus(BookStatus.reading) >= deskCapacity) {
        throw const DeskFull();
      }
      if (status == BookStatus.reading) {
        await _database.deleteScatterOfBook(bookId);
      }
      final sortOrder = status == BookStatus.dong
          ? await _placementIn((await _database.findPile(row.pileId))!)
          : null;
      final now = _now();
      await _write(
        bookId,
        _statusChange(row.status, status, sortOrder, now),
        now,
      );
      await _database.recordStatus(
        bookId,
        from: row.status,
        to: status,
        at: now,
      );
      return (await getBook(bookId))!;
    });
  }

  BooksCompanion _statusChange(
    BookStatus from,
    BookStatus to,
    int? sortOrder,
    DateTime now,
  ) => switch (to) {
    BookStatus.reading => BooksCompanion(
      status: Value(to),
      startedAt: Value(now),
      finishedAt: const Value(null),
    ),
    BookStatus.finished ||
    BookStatus.dnf => BooksCompanion(status: Value(to), finishedAt: Value(now)),
    BookStatus.dong => BooksCompanion(
      status: Value(to),
      startedAt: const Value(null),
      finishedAt: const Value(null),
      sortOrder: Value(sortOrder),
    ),
    BookStatus.wish => throw InvalidStatusTransition(from, to),
  };

  @override
  Future<Book> markBought(
    String bookId, {
    double? price,
    DateTime? purchasedAt,
    String? targetPileId,
  }) {
    return _database.transaction(() async {
      final row = await _findRow(bookId);
      if (row == null) throw BookNotFound(bookId);
      return await _markBought(
        row,
        price: price,
        purchasedAt: purchasedAt,
        targetPileId: targetPileId,
      );
    });
  }

  Future<Book> _markBought(
    BookRow row, {
    double? price,
    DateTime? purchasedAt,
    String? targetPileId,
  }) async {
    if (row.status != BookStatus.wish) {
      throw InvalidStatusTransition(row.status, BookStatus.dong);
    }
    final pileId = targetPileId ?? Pile.defaultId;
    final pile = await _database.findPile(pileId);
    if (pile == null) throw PileNotFound(pileId);
    if (pile.kind != PileKind.dong) throw WrongPileKind(pileId, PileKind.dong);
    final now = _now();
    final sortOrder = await _placementIn(pile);
    await _database.deleteScatterOfBook(row.id);
    await _write(
      row.id,
      BooksCompanion(
        status: const Value(BookStatus.dong),
        pileId: Value(pileId),
        pricePaid: Value(price),
        purchasedAt: Value((purchasedAt ?? now).toUtc()),
        sortOrder: Value(sortOrder),
      ),
      now,
    );
    await _database.recordStatus(
      row.id,
      from: row.status,
      to: BookStatus.dong,
      at: now,
    );
    return (await getBook(row.id))!;
  }

  @override
  Future<Book> readAgain(String bookId) {
    return _database.transaction(() async {
      final row = await _findRow(bookId);
      if (row == null) throw BookNotFound(bookId);
      final finishedAt = row.finishedAt;
      if (row.status != BookStatus.finished || finishedAt == null) {
        throw InvalidStatusTransition(row.status, BookStatus.dong);
      }
      final pile = (await _database.findPile(Pile.defaultId))!;
      final now = _now();
      await _write(
        bookId,
        BooksCompanion(
          status: const Value(BookStatus.dong),
          pileId: Value(pile.id),
          startedAt: const Value(null),
          finishedAt: const Value(null),
          sortOrder: Value(await _placementIn(pile)),
          pastReads: Value([
            ...row.pastReads,
            BookRead(
              startedAt: row.startedAt,
              finishedAt: finishedAt,
              returnedAt: now,
            ),
          ]),
        ),
        now,
      );
      await _database.recordStatus(
        bookId,
        from: row.status,
        to: BookStatus.dong,
        at: now,
      );
      return (await getBook(bookId))!;
    });
  }

  @override
  Future<void> deleteWish(String bookId) {
    return _database.transaction(() async {
      final row = await _findRow(bookId);
      if (row == null) throw BookNotFound(bookId);
      if (row.status != BookStatus.wish) throw NotAWish(bookId, row.status);
      await _remove(bookId);
    });
  }

  @override
  Future<void> undoAdd(String bookId) {
    return _database.transaction(() async {
      final row = await _findRow(bookId);
      if (row == null) throw BookNotFound(bookId);
      final untouched =
          (row.status == BookStatus.wish || row.status == BookStatus.dong) &&
          row.startedAt == null &&
          row.pastReads.isEmpty;
      if (!untouched) throw AddNotUndoable(bookId, row.status);
      await _remove(bookId);
    });
  }

  Future<void> _remove(String bookId) async {
    await _database.deleteScatterOfBook(bookId);
    final now = _now();
    await _write(
      bookId,
      BooksCompanion(deletedAt: Value(now.millisecondsSinceEpoch)),
      now,
    );
  }

  Future<void> _write(String bookId, BooksCompanion change, DateTime at) =>
      _database.edit(_books, _books.id.equals(bookId), change, at: at);

  Future<int> _countWithStatus(BookStatus status) {
    final count = _books.id.count();
    final query = _database.selectOnly(_books)
      ..addColumns([count])
      ..where(_books.status.equalsValue(status) & _database.isLiveBook);
    return query.map((row) => row.read(count)!).getSingle();
  }

  @override
  Future<int> countBooks() {
    final count = _books.id.count();
    final query = _database.selectOnly(_books)
      ..addColumns([count])
      ..where(_books.deletedAt.isNull());
    return query.map((row) => row.read(count)!).getSingle();
  }

  @override
  Future<List<Book>> booksWithStatus(Set<BookStatus> statuses) async {
    final query = _database.liveBooks(
      where: _books.status.isInValues(statuses),
    );
    return _toBooks(await query.get());
  }

  @override
  Stream<Book?> watchBook(String id) {
    final query = _database.liveBooks(where: _books.id.equals(id));
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _toBook(row),
    );
  }

  @override
  Future<Book> rate(String bookId, int? rating) {
    if (rating != null && (rating < minRating || rating > maxRating)) {
      throw RangeError.range(rating, minRating, maxRating, 'rating');
    }
    return _update(bookId, BooksCompanion(rating: Value(rating)));
  }

  @override
  Future<Book> saveNotes(String bookId, String? notes) {
    final trimmed = notes?.trim();
    return _update(
      bookId,
      BooksCompanion(
        notes: Value(trimmed == null || trimmed.isEmpty ? null : trimmed),
      ),
    );
  }

  @override
  Future<Book> setSpineColor(String bookId, int argb) =>
      _derive(bookId, BooksCompanion(spineColor: Value(argb)));

  @override
  Future<Book> setDimensions(String bookId, BookDimensions dimensions) =>
      _derive(
        bookId,
        BooksCompanion(
          heightMm: Value(dimensions.heightMm),
          widthMm: Value(dimensions.widthMm),
          thicknessMm: Value(dimensions.thicknessMm),
        ),
      );

  @override
  Future<Book> setSizeClass(String bookId, SizeClass? sizeClass) =>
      _update(bookId, BooksCompanion(sizeClass: Value(sizeClass)));

  @override
  Future<Book> setSpinePhoto(String bookId, String? photo) => _update(
    bookId,
    BooksCompanion(spinePhoto: Value(photo), spinePhotoKey: const Value(null)),
  );

  @override
  Future<Book> setSpineFinish(String bookId, SpineFinish? finish) =>
      _update(bookId, BooksCompanion(spineFinish: Value(finish)));

  @override
  Future<Set<String>> spinePhotos() => _photosIn(_books.spinePhoto);

  @override
  Future<Set<String>> coverPhotos() => _photosIn(_books.coverPath);

  Future<Set<String>> _photosIn(GeneratedColumn<String> photo) async {
    final query = _database.selectOnly(_books)
      ..addColumns([photo])
      ..where(photo.isNotNull() & _books.deletedAt.isNull());
    final rows = await query.get();
    return {for (final row in rows) row.read(photo)!};
  }

  Future<Book> _update(String bookId, BooksCompanion change) =>
      _change(bookId, () => _write(bookId, change, _now()));

  Future<Book> _derive(String bookId, BooksCompanion change) => _change(
    bookId,
    () => _database.derive(_books, _books.id.equals(bookId), change),
  );

  Future<Book> _change(String bookId, Future<void> Function() write) {
    return _database.transaction(() async {
      if (await _findRow(bookId) == null) throw BookNotFound(bookId);
      await write();
      return (await getBook(bookId))!;
    });
  }

  Future<BookRow?> _findRow(String id) {
    return _database.liveBooks(where: _books.id.equals(id)).getSingleOrNull();
  }

  static String? _fileNameOf(String? path) => path?.split('/').last;

  String? _coverPathOf(String? stored) =>
      stored == null ? null : '$_coverFolder/${_fileNameOf(stored)}';

  List<Book> _toBooks(List<BookRow> rows) => rows.map(_toBook).toList();

  Book _toBook(BookRow row) => Book(
    id: row.id,
    title: row.title,
    authors: row.authors,
    status: row.status,
    pileId: row.pileId,
    addedAt: row.addedAt,
    pageCount: row.pageCount,
    coverUrl: row.coverUrl,
    coverPath: _coverPathOf(row.coverPath),
    isbn: row.isbn,
    googleBooksId: row.googleBooksId,
    pricePaid: row.pricePaid,
    purchasedAt: row.purchasedAt,
    startedAt: row.startedAt,
    finishedAt: row.finishedAt,
    rating: row.rating,
    notes: row.notes,
    spineColor: row.spineColor,
    sortOrder: row.sortOrder,
    pastReads: row.pastReads,
    categories: row.categories,
    dimensions: BookDimensions(
      heightMm: row.heightMm,
      widthMm: row.widthMm,
      thicknessMm: row.thicknessMm,
    ),
    sizeClass: row.sizeClass,
    spinePhoto: row.spinePhoto,
    spineFinish: row.spineFinish,
  );
}
