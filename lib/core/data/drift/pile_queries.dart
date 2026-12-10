import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:drift/drift.dart';

const List<BookStatus> stackedStatuses = [BookStatus.dong, BookStatus.wish];

extension PileQueries on AppDatabase {
  Expression<bool> stackedIn($BooksTable book, String pileId) =>
      book.pileId.equals(pileId) & book.status.isInValues(stackedStatuses);

  Future<PileRow?> findPile(String pileId) {
    final query = select(piles)..where((p) => p.id.equals(pileId));
    return query.getSingleOrNull();
  }

  Future<List<String>> stackedBookIds(String pileId) {
    final query = selectOnly(books)
      ..addColumns([books.id])
      ..where(stackedIn(books, pileId));
    return query.map((row) => row.read(books.id)!).get();
  }

  Future<int> nextTopSortOrder(String pileId) async {
    final highest = books.sortOrder.max();
    final query = selectOnly(books)
      ..addColumns([highest])
      ..where(stackedIn(books, pileId));
    final current = await query.map((row) => row.read(highest)).getSingle();
    return current == null ? 0 : current + 1;
  }

  Future<void> deleteScatterOfBook(String bookId) =>
      (delete(pileScatter)..where((s) => s.bookId.equals(bookId))).go();

  Future<void> deleteScatterOfPile(String pileId) =>
      (delete(pileScatter)..where((s) => s.pileId.equals(pileId))).go();
}
