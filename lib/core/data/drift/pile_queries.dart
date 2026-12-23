import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/drift.dart';

const List<BookStatus> stackedStatuses = [BookStatus.dong, BookStatus.wish];

extension PileQueries on AppDatabase {
  Expression<bool> get isLiveBook =>
      books.deletedAt.isNull() & books.aside.not();

  Expression<bool> get isLivePile =>
      piles.deletedAt.isNull() & piles.aside.not();

  Expression<bool> get isAsideBook => books.deletedAt.isNull() & books.aside;

  Expression<bool> get isStacked =>
      isLiveBook & books.status.isInValues(stackedStatuses);

  Expression<String> get pileOfBook => coalesce([
    subqueryExpression(
      selectOnly(piles)
        ..addColumns([piles.id])
        ..where(piles.id.equalsExp(books.pileId) & isLivePile),
    ),
    Constant(PileKind.wish.defaultPileId).iif(
      books.status.equalsValue(BookStatus.wish),
      Constant(PileKind.dong.defaultPileId),
    ),
  ]);

  Expression<bool> stackedIn(String pileId) =>
      pileOfBook.equals(pileId) & isStacked;

  Selectable<BookRow> liveBooks({
    Expression<bool>? where,
    List<OrderingTerm> orderBy = const [],
  }) {
    final pile = pileOfBook;
    final query = select(books).addColumns([pile])
      ..where(where == null ? isLiveBook : isLiveBook & where)
      ..orderBy(orderBy);
    return query.map(
      (row) => row.readTable(books).copyWith(pileId: row.read(pile)),
    );
  }

  Future<PileRow?> findPile(String pileId) {
    final query = select(piles)..where((p) => p.id.equals(pileId) & isLivePile);
    return query.getSingleOrNull();
  }

  Future<List<String>> stackedBookIds(String pileId) {
    final query = selectOnly(books)
      ..addColumns([books.id])
      ..where(stackedIn(pileId));
    return query.map((row) => row.read(books.id)!).get();
  }

  Future<int> nextTopSortOrder(String pileId) async {
    final highest = books.sortOrder.max();
    final query = selectOnly(books)
      ..addColumns([highest])
      ..where(stackedIn(pileId));
    final current = await query.map((row) => row.read(highest)).getSingle();
    return current == null ? 0 : current + 1;
  }

  Future<void> deleteStrayScatter() async {
    final query = select(pileScatter).join([
      innerJoin(books, books.id.equalsExp(pileScatter.bookId)),
    ])..where((pileOfBook.equalsExp(pileScatter.pileId) & isStacked).not());
    for (final row in await query.get()) {
      await deleteScatterOfBook(row.readTable(pileScatter).bookId);
    }
  }

  Future<void> deleteScatterOfBook(String bookId) =>
      (delete(pileScatter)..where((s) => s.bookId.equals(bookId))).go();

  Future<void> deleteScatterOfPile(String pileId) =>
      (delete(pileScatter)..where((s) => s.pileId.equals(pileId))).go();
}
