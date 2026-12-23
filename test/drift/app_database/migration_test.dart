import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/drift/drift_explore_repository.dart';
import 'package:book_shelved/core/data/drift/drift_pile_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;
import 'generated/schema_v8.dart' as v8;
import 'generated/schema_v9.dart' as v9;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  group('schema', () {
    const versions = GeneratedHelper.versions;
    for (final (i, from) in versions.indexed) {
      for (final to in versions.skip(i + 1)) {
        test('migrates from v$from to v$to', () async {
          final schema = await verifier.schemaAt(from);
          final database = AppDatabase(schema.newConnection());
          await verifier.migrateAndValidate(database, to);
          await database.close();
        });
      }
    }
  });

  group('v1 to the current version keeps the data', () {
    final created = DateTime.utc(2026, 1, 2, 3, 4, 5);
    final added = DateTime.utc(2026, 2, 3);
    final bought = DateTime.utc(2025, 12, 24);
    final started = DateTime.utc(2026, 3, 4);
    late AppDatabase database;

    setUp(() async {
      final schema = await verifier.schemaAt(1);
      final old = v1.DatabaseAtV1(schema.newConnection());
      await old.batch(
        (batch) => batch
          ..insertAll(old.piles, [
            v1.PilesCompanion.insert(
              id: Pile.defaultId,
              name: AppDatabase.mainPileName,
              sortOrder: 0,
              createdAt: created.toIso8601String(),
            ),
            v1.PilesCompanion.insert(
              id: 'comics',
              name: 'Comics',
              sortOrder: 1,
              createdAt: created.toIso8601String(),
            ),
          ])
          ..insertAll(old.books, [
            v1.BooksCompanion.insert(
              id: 'old',
              title: 'นิยายเก่า',
              authors: 'A\u001fB',
              status: 'dong',
              pileId: Pile.defaultId,
              addedAt: added.toIso8601String(),
              purchasedAt: Value(bought.toIso8601String()),
              pricePaid: const Value(325.5),
              pageCount: const Value(412),
              spineColor: const Value(0xFF336699),
            ),
            v1.BooksCompanion.insert(
              id: 'new',
              title: 'New',
              authors: '',
              status: 'dong',
              pileId: Pile.defaultId,
              addedAt: added.toIso8601String(),
            ),
            v1.BooksCompanion.insert(
              id: 'desk',
              title: 'Desk',
              authors: '',
              status: 'reading',
              pileId: 'comics',
              addedAt: added.toIso8601String(),
              startedAt: Value(started.toIso8601String()),
            ),
          ]),
      );
      await old.close();
      database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(database, database.schemaVersion);
    });

    tearDown(() => database.close());

    test('existing piles become dong piles in default order', () async {
      final piles = await DriftPileRepository(database).watchPiles().first;

      expect(piles.where((p) => p.kind == PileKind.dong).map((p) => p.id), [
        Pile.defaultId,
        'comics',
      ]);
      expect(
        piles.map((p) => p.orderMode),
        everyElement(PileOrderMode.defaultOrder),
      );
    });

    test('adds the default wish pile after the existing piles', () async {
      final wish = await DriftPileRepository(database)
          .getDefaultPile(PileKind.wish);

      expect(wish.id, Pile.defaultWishId);
      expect(wish.name, AppDatabase.wishPileName);
      expect(wish.kind, PileKind.wish);
      expect(wish.sortOrder, 2);
    });

    test('books keep every field and have no custom order', () async {
      final books = DriftBookRepository(database);

      expect(
        await books.getBook('old'),
        Book(
          id: 'old',
          title: 'นิยายเก่า',
          authors: const ['A', 'B'],
          status: BookStatus.dong,
          pileId: Pile.defaultId,
          addedAt: added,
          purchasedAt: bought,
          pricePaid: 325.5,
          pageCount: 412,
          spineColor: 0xFF336699,
        ),
      );
      expect((await books.getBook('desk'))?.startedAt, started);
      expect(await books.countBooks(), 3);
    });

    test('the pile still stacks by dong age', () async {
      final pile = await DriftBookRepository(database)
          .watchPile(Pile.defaultId)
          .first;

      expect(pile.map((b) => b.id), ['new', 'old']);
    });

    test('scatter starts empty', () async {
      expect(
        await DriftPileRepository(database).watchScatter(Pile.defaultId).first,
        isEmpty,
      );
    });
  });

  test(
    'v2 to v3 turns ISBN-10s into ISBN-13s and starts with no past reads',
    () async {
      final schema = await verifier.schemaAt(2);
      final old = v2.DatabaseAtV2(schema.newConnection());
      final at = DateTime.utc(2026).toIso8601String();
      v2.BooksCompanion row(String id, String? isbn) =>
          v2.BooksCompanion.insert(
            id: id,
            title: id,
            authors: '',
            status: 'finished',
            pileId: Pile.defaultId,
            addedAt: at,
            finishedAt: Value(at),
            isbn: Value(isbn),
          );
      await old.batch(
        (batch) => batch
          ..insert(
            old.piles,
            v2.PilesCompanion.insert(
              id: Pile.defaultId,
              name: 'Main',
              sortOrder: 0,
              createdAt: at,
            ),
          )
          ..insertAll(old.books, [
            row('ten', '0441172717'),
            row('thirteen', '9780593099322'),
            row('none', null),
          ]),
      );
      await old.close();
      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(database, database.schemaVersion);
      final books = DriftBookRepository(database);

      expect((await books.getBook('ten'))?.isbn, '9780441172719');
      expect((await books.getBook('thirteen'))?.isbn, '9780593099322');
      final none = await books.getBook('none');
      expect(none?.isbn, isNull);
      expect(none?.pastReads, isEmpty);
      expect(none?.timesRead, 1);
      await database.close();
    },
  );

  test('v3 to v4 keeps the books and starts with no categories', () async {
    final schema = await verifier.schemaAt(3);
    final old = v3.DatabaseAtV3(schema.newConnection());
    final at = DateTime.utc(2026).toIso8601String();
    await old.batch(
      (batch) => batch
        ..insert(
          old.piles,
          v3.PilesCompanion.insert(
            id: Pile.defaultId,
            name: 'Main',
            sortOrder: 0,
            createdAt: at,
          ),
        )
        ..insert(
          old.books,
          v3.BooksCompanion.insert(
            id: 'kept',
            title: 'Kept',
            authors: 'A',
            status: 'dong',
            pileId: Pile.defaultId,
            addedAt: at,
          ),
        ),
    );
    await old.close();
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, database.schemaVersion);

    final kept = await DriftBookRepository(database).getBook('kept');
    expect(kept?.authors, ['A']);
    expect(kept?.categories, isEmpty);
    expect(await DriftExploreRepository(database).swipes(), isEmpty);
    await database.close();
  });

  test('v4 to v5 keeps the books and starts with estimated sizes', () async {
    final schema = await verifier.schemaAt(4);
    final old = v4.DatabaseAtV4(schema.newConnection());
    final at = DateTime.utc(2026).toIso8601String();
    await old.batch(
      (batch) => batch
        ..insert(
          old.piles,
          v4.PilesCompanion.insert(
            id: Pile.defaultId,
            name: 'Main',
            sortOrder: 0,
            createdAt: at,
          ),
        )
        ..insert(
          old.books,
          v4.BooksCompanion.insert(
            id: 'kept',
            title: 'Kept',
            authors: 'A',
            status: 'dong',
            pileId: Pile.defaultId,
            addedAt: at,
            pageCount: const Value(300),
          ),
        ),
    );
    await old.close();
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, database.schemaVersion);

    final kept = await DriftBookRepository(database).getBook('kept');
    expect(kept?.dimensions, BookDimensions.none);
    expect(kept?.sizeClass, isNull);
    expect(kept?.spinePhoto, isNull);
    expect(kept?.size.source, SizeSource.estimate);
    await database.close();
  });

  test('v5 to v6 keeps the library and queues all of it for sync', () async {
    final schema = await verifier.schemaAt(5);
    final old = v5.DatabaseAtV5(schema.newConnection());
    final at = DateTime.utc(2026).toIso8601String();
    await old.batch(
      (batch) => batch
        ..insertAll(old.piles, [
          for (final (order, id) in [
            Pile.defaultId,
            Pile.defaultWishId,
            'trip',
          ].indexed)
            v5.PilesCompanion.insert(
              id: id,
              name: id,
              sortOrder: order,
              createdAt: at,
            ),
        ])
        ..insert(
          old.books,
          v5.BooksCompanion.insert(
            id: 'kept',
            title: 'Kept',
            authors: 'A',
            status: 'dong',
            pileId: 'trip',
            addedAt: at,
            spinePhoto: const Value('spine.png'),
          ),
        )
        ..insert(
          old.pileScatter,
          v5.PileScatterCompanion.insert(
            pileId: 'trip',
            bookId: 'kept',
            x: 0.1,
            y: 0.2,
            angle: 0.3,
          ),
        ),
    );
    await old.close();
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, database.schemaVersion);

    final kept = await DriftBookRepository(database).getBook('kept');
    expect(kept?.pileId, 'trip');
    expect(kept?.spinePhoto, 'spine.png');
    final piles = DriftPileRepository(database);
    expect((await piles.watchPiles().first).map((pile) => pile.id), [
      Pile.defaultId,
      Pile.defaultWishId,
      'trip',
    ]);
    expect(await piles.watchScatter('trip').first, hasLength(1));
    final book = await database.select(database.books).getSingle();
    expect((book.unsent, book.updatedAt, book.deletedAt), (true, 0, null));
    for (final pile in await database.select(database.piles).get()) {
      expect((pile.unsent, pile.updatedAt, pile.deletedAt), (true, 0, null));
    }
    await database.close();
  });

  test('v6 to v7 keeps every book on its pile', () async {
    final schema = await verifier.schemaAt(6);
    final old = v6.DatabaseAtV6(schema.newConnection());
    await old
        .into(old.books)
        .insert(
          v6.BooksCompanion.insert(
            id: 'kept',
            title: 'Kept',
            authors: 'A',
            status: 'dong',
            pileId: Pile.defaultId,
            addedAt: '2026-01-01T00:00:00.000Z',
          ),
        );
    await old.close();
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, database.schemaVersion);

    expect(await DriftBookRepository(database).getBook('kept'), isNotNull);
    await database.close();
  });

  test('v7 to v8 keeps the photos, which wait to be uploaded', () async {
    final schema = await verifier.schemaAt(7);
    final old = v7.DatabaseAtV7(schema.newConnection());
    await old
        .into(old.books)
        .insert(
          v7.BooksCompanion.insert(
            id: 'kept',
            title: 'Kept',
            authors: 'A',
            status: 'dong',
            pileId: Pile.defaultId,
            addedAt: '2026-01-01T00:00:00.000Z',
            coverPath: const Value('cover.jpg'),
            spinePhoto: const Value('spine.png'),
          ),
        );
    await old.close();
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, database.schemaVersion);

    final book = await database.select(database.books).getSingle();
    expect((book.coverPath, book.coverPhotoKey), ('cover.jpg', null));
    expect((book.spinePhoto, book.spinePhotoKey), ('spine.png', null));
    await database.close();
  });

  test('v8 to v9 keeps books and piles, without a finish', () async {
    final schema = await verifier.schemaAt(8);
    final old = v8.DatabaseAtV8(schema.newConnection());
    await old
        .into(old.piles)
        .insert(
          v8.PilesCompanion.insert(
            id: 'trip',
            name: 'Trip',
            sortOrder: 2,
            createdAt: '2026-01-01T00:00:00.000Z',
          ),
        );
    await old
        .into(old.books)
        .insert(
          v8.BooksCompanion.insert(
            id: 'kept',
            title: 'Kept',
            authors: 'A',
            status: 'dong',
            pileId: 'trip',
            addedAt: '2026-01-01T00:00:00.000Z',
          ),
        );
    await old.close();
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, database.schemaVersion);

    final book = await database.select(database.books).getSingle();
    final pile = await (database.select(
      database.piles,
    )..where((p) => p.id.equals('trip'))).getSingleOrNull();
    expect((book.pileId, book.spineFinish), ('trip', null));
    expect((pile?.name, pile?.spineFinish), ('Trip', null));
    await database.close();
  });

  test('v9 to v10 keeps books and events, and starts with no goal', () async {
    final schema = await verifier.schemaAt(9);
    final old = v9.DatabaseAtV9(schema.newConnection());
    await old
        .into(old.books)
        .insert(
          v9.BooksCompanion.insert(
            id: 'kept',
            title: 'Kept',
            authors: 'A',
            status: 'reading',
            pileId: Pile.defaultId,
            addedAt: '2026-01-01T00:00:00.000Z',
          ),
        );
    await old
        .into(old.statusEvents)
        .insert(
          v9.StatusEventsCompanion.insert(
            id: 'started',
            bookId: 'kept',
            fromStatus: const Value('dong'),
            toStatus: 'reading',
            at: '2026-02-01T00:00:00.000Z',
          ),
        );
    await old.close();
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, database.schemaVersion);

    final books = DriftBookRepository(database);
    final january = await books
        .watchUnread(at: DateTime.utc(2026, 1, 15))
        .first;
    expect(january.single.title, 'Kept');
    expect(await books.watchUnread().first, isEmpty);
    expect(await database.select(database.goals).get(), isEmpty);
    expect(await database.select(database.pileSnapshots).get(), isEmpty);
    await database.close();
  });
}
