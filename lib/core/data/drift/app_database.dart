import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.steps.dart';
import 'package:book_shelved/core/data/drift/tables.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Piles, Books, PileScatter])
class AppDatabase extends _$AppDatabase {
  new(super.e);

  static final String mainPileName = PileKind.dong.defaultPileName;
  static final String wishPileName = PileKind.wish.defaultPileName;

  @override
  int get schemaVersion => 2;

  Set<TableInfo<Table, Object?>> get localOnlyTables => {pileScatter};

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _insertDefaultPile(
        id: Pile.defaultId,
        name: mainPileName,
        kind: PileKind.dong,
      );
      await _insertDefaultPile(
        id: Pile.defaultWishId,
        name: wishPileName,
        kind: PileKind.wish,
      );
    },
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.addColumn(schema.piles, schema.piles.kind);
        await m.addColumn(schema.piles, schema.piles.orderMode);
        await m.addColumn(schema.books, schema.books.sortOrder);
        await m.createTable(schema.pileScatter);
        await _insertDefaultPile(
          id: Pile.defaultWishId,
          name: wishPileName,
          kind: PileKind.wish,
        );
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _insertDefaultPile({
    required String id,
    required String name,
    required PileKind kind,
  }) => customInsert(
    'INSERT OR IGNORE INTO piles (id, name, sort_order, created_at, kind) '
    'SELECT ?, ?, COALESCE(MAX(sort_order) + 1, 0), ?, ? FROM piles',
    variables: [
      Variable.withString(id),
      Variable.withString(name),
      Variable<DateTime>(DateTime.now().toUtc()),
      Variable.withString(kind.name),
    ],
  );
}
