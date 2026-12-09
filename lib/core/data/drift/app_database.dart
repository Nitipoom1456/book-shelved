import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/tables.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Piles, Books])
class AppDatabase extends _$AppDatabase {
  new(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await into(piles).insert(
        PilesCompanion.insert(
          id: Pile.defaultId,
          name: 'Main',
          sortOrder: 0,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
