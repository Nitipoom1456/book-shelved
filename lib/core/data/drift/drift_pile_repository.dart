import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:drift/drift.dart';

class DriftPileRepository implements PileRepository {
  new(this._database);

  final AppDatabase _database;

  @override
  Stream<List<Pile>> watchPiles() {
    final query = _database.select(_database.piles)
      ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]);
    return query.watch().map((rows) => rows.map(_toPile).toList());
  }

  @override
  Future<Pile> getDefaultPile() async {
    final query = _database.select(_database.piles)
      ..where((p) => p.id.equals(Pile.defaultId));
    return _toPile(await query.getSingle());
  }

  Pile _toPile(PileRow row) => Pile(
    id: row.id,
    name: row.name,
    sortOrder: row.sortOrder,
    createdAt: row.createdAt,
  );
}
