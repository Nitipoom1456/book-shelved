import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

class DriftBookRepository implements BookRepository {
  new(this._database, {DateTime Function()? now})
    : _now = now ?? (() => DateTime.now().toUtc());

  final AppDatabase _database;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  $BooksTable get _books => _database.books;

  @override
  Stream<List<Book>> watchPile(String pileId) {
    final query = _database.select(_books)
      ..where((b) => b.pileId.equals(pileId))
      ..where((b) => b.status.equalsValue(BookStatus.dong));
    return query.watch().map(
      (rows) => _toBooks(rows)..sort(Book.byDongAgeNewestFirst),
    );
  }

  @override
  Stream<List<Book>> watchDesk() {
    final query = _database.select(_books)
      ..where((b) => b.status.equalsValue(BookStatus.reading))
      ..orderBy([(b) => OrderingTerm.asc(b.startedAt)]);
    return query.watch().map(_toBooks);
  }

  @override
  Future<Book?> getBook(String id) async {
    final row = await _findRow(id);
    return row == null ? null : _toBook(row);
  }

  @override
  Future<Book> addBook(NewBook book) async {
    final title = book.title.trim();
    if (title.isEmpty) {
      throw ArgumentError.value(book.title, 'title', 'must not be blank');
    }
    final id = _uuid.v4();
    final pileId = book.pileId ?? Pile.defaultId;
    return await _database.transaction(() async {
      if (!await _pileExists(pileId)) throw PileNotFound(pileId);
      await _database
          .into(_books)
          .insert(
            BooksCompanion.insert(
              id: id,
              title: title,
              authors: book.authors,
              status: BookStatus.dong,
              pileId: pileId,
              addedAt: _now(),
              pageCount: Value(book.pageCount),
              coverUrl: Value(book.coverUrl),
              coverPath: Value(book.coverPath),
              isbn: Value(book.isbn),
              googleBooksId: Value(book.googleBooksId),
              pricePaid: Value(book.pricePaid),
              purchasedAt: Value(book.purchasedAt?.toUtc()),
              spineColor: Value(book.spineColor),
            ),
          );
      return (await getBook(id))!;
    });
  }

  Future<bool> _pileExists(String pileId) async {
    final query = _database.select(_database.piles)
      ..where((p) => p.id.equals(pileId));
    return await query.getSingleOrNull() != null;
  }

  @override
  Future<Book> changeStatus(String bookId, BookStatus status) {
    return _database.transaction(() async {
      final row = await _findRow(bookId);
      if (row == null) throw BookNotFound(bookId);
      if (!row.status.canTransitionTo(status)) {
        throw InvalidStatusTransition(row.status, status);
      }
      if (status == BookStatus.reading &&
          await _countWithStatus(BookStatus.reading) >= deskCapacity) {
        throw const DeskFull();
      }
      await (_database.update(
        _books,
      )..where((b) => b.id.equals(bookId))).write(_statusChange(status));
      return (await getBook(bookId))!;
    });
  }

  BooksCompanion _statusChange(BookStatus status) => switch (status) {
    BookStatus.reading => BooksCompanion(
      status: Value(status),
      startedAt: Value(_now()),
      finishedAt: const Value(null),
    ),
    BookStatus.finished || BookStatus.dnf => BooksCompanion(
      status: Value(status),
      finishedAt: Value(_now()),
    ),
    BookStatus.dong => BooksCompanion(
      status: Value(status),
      startedAt: const Value(null),
      finishedAt: const Value(null),
    ),
  };

  Future<int> _countWithStatus(BookStatus status) {
    final count = _books.id.count();
    final query = _database.selectOnly(_books)
      ..addColumns([count])
      ..where(_books.status.equalsValue(status));
    return query.map((row) => row.read(count)!).getSingle();
  }

  @override
  Future<int> countBooks() {
    final count = _books.id.count();
    final query = _database.selectOnly(_books)..addColumns([count]);
    return query.map((row) => row.read(count)!).getSingle();
  }

  @override
  Stream<Book?> watchBook(String id) {
    final query = _database.select(_books)..where((b) => b.id.equals(id));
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
      _update(bookId, BooksCompanion(spineColor: Value(argb)));

  Future<Book> _update(String bookId, BooksCompanion change) {
    return _database.transaction(() async {
      final updated = await (_database.update(
        _books,
      )..where((b) => b.id.equals(bookId))).write(change);
      if (updated == 0) throw BookNotFound(bookId);
      return (await getBook(bookId))!;
    });
  }

  Future<BookRow?> _findRow(String id) {
    final query = _database.select(_books)..where((b) => b.id.equals(id));
    return query.getSingleOrNull();
  }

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
    coverPath: row.coverPath,
    isbn: row.isbn,
    googleBooksId: row.googleBooksId,
    pricePaid: row.pricePaid,
    purchasedAt: row.purchasedAt,
    startedAt: row.startedAt,
    finishedAt: row.finishedAt,
    rating: row.rating,
    notes: row.notes,
    spineColor: row.spineColor,
  );
}
