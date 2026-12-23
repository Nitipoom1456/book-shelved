import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/drift/app_database.steps.dart';
import 'package:book_shelved/core/data/drift/tables.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/isbn.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Piles,
    Books,
    PileScatter,
    ExploreSwipes,
    ExploreStash,
    StatusEvents,
    Goals,
    PileSnapshots,
    SyncState,
  ],
)
class AppDatabase extends _$AppDatabase {
  new(super.e);

  static final String mainPileName = PileKind.dong.defaultPileName;
  static final String wishPileName = PileKind.wish.defaultPileName;

  @override
  int get schemaVersion => 10;

  Set<TableInfo<Table, Object?>> get localOnlyTables => {
    pileScatter,
    exploreStash,
    pileSnapshots,
    syncState,
  };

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
      from2To3: (m, schema) async {
        await m.addColumn(schema.books, schema.books.pastReads);
        await _normalizeIsbns();
        await m.createIndex(schema.booksIsbn);
      },
      from3To4: (m, schema) async {
        await m.addColumn(schema.books, schema.books.categories);
        await m.createTable(schema.exploreSwipes);
        await m.createTable(schema.exploreStash);
      },
      from4To5: (m, schema) async {
        await m.addColumn(schema.books, schema.books.heightMm);
        await m.addColumn(schema.books, schema.books.widthMm);
        await m.addColumn(schema.books, schema.books.thicknessMm);
        await m.addColumn(schema.books, schema.books.sizeClass);
        await m.addColumn(schema.books, schema.books.spinePhoto);
      },
      from5To6: (m, schema) async {
        await m.addColumn(schema.piles, schema.piles.updatedAt);
        await m.addColumn(schema.piles, schema.piles.deletedAt);
        await m.addColumn(schema.piles, schema.piles.unsent);
        await m.alterTable(
          TableMigration(
            schema.books,
            newColumns: [
              schema.books.updatedAt,
              schema.books.deletedAt,
              schema.books.unsent,
              schema.books.spinePhotoKey,
            ],
          ),
        );
        await m.addColumn(schema.exploreSwipes, schema.exploreSwipes.deletedAt);
        await m.addColumn(schema.exploreSwipes, schema.exploreSwipes.unsent);
        await m.createTable(schema.statusEvents);
        await m.createTable(schema.syncState);
      },
      from6To7: (m, schema) async {
        await m.addColumn(schema.piles, schema.piles.aside);
        await m.addColumn(schema.books, schema.books.aside);
      },
      from7To8: (m, schema) async {
        await m.addColumn(schema.books, schema.books.coverPhotoKey);
      },
      from8To9: (m, schema) async {
        await m.addColumn(schema.piles, schema.piles.spineFinish);
        await m.addColumn(schema.books, schema.books.spineFinish);
      },
      from9To10: (m, schema) async {
        await m.createTable(schema.goals);
        await m.createTable(schema.pileSnapshots);
        await m.createIndex(schema.statusEventsBookAt);
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _normalizeIsbns() async {
    final rows = await customSelect(
      'SELECT id, isbn FROM books WHERE isbn IS NOT NULL',
    ).get();
    for (final row in rows) {
      await customUpdate(
        'UPDATE books SET isbn = ? WHERE id = ?',
        variables: [
          Variable<String>(normalizeIsbn(row.read<String>('isbn'))),
          Variable.withString(row.read<String>('id')),
        ],
      );
    }
  }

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
