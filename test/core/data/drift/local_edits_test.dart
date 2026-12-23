import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/drift/drift_explore_repository.dart';
import 'package:book_shelved/core/data/drift/drift_pile_repository.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftBookRepository books;
  late DriftPileRepository piles;
  late DriftExploreRepository explore;
  late DateTime clock;
  late Map<String, String> ids;
  late String swipe;

  setUp(() async {
    clock = DateTime.utc(2026, 12, 23, 9);
    DateTime now() => clock;
    database = AppDatabase(NativeDatabase.memory());
    books = DriftBookRepository(database, now: now);
    piles = DriftPileRepository(database, now: now);
    explore = DriftExploreRepository(database, now: now);
    final trip = await piles.createPile('Trip', PileKind.dong);
    ids = {
      'main': Pile.defaultId,
      'wishlist': Pile.defaultWishId,
      'trip': trip.id,
    };
    for (final (name, pile) in [
      ('dong', null),
      ('other', null),
      ('packed', trip.id),
      ('wish', Pile.defaultWishId),
      ('reading', null),
      ('finished', null),
    ]) {
      ids[name] = (await books.addBook(NewBook(title: name, pileId: pile))).id;
    }
    await books.changeStatus(ids['reading']!, BookStatus.reading);
    await books.changeStatus(ids['finished']!, BookStatus.reading);
    await books.changeStatus(ids['finished']!, BookStatus.finished);
    swipe = (await explore.record(
      const CatalogBook(title: 'Card'),
      SwipeDirection.skip,
    )).id;
    await database.batch(
      (batch) => batch
        ..update(database.books, const BooksCompanion(unsent: Value(false)))
        ..update(database.piles, const PilesCompanion(unsent: Value(false)))
        ..update(
          database.statusEvents,
          const StatusEventsCompanion(unsent: Value(false)),
        )
        ..update(
          database.exploreSwipes,
          const ExploreSwipesCompanion(unsent: Value(false)),
        ),
    );
    clock = clock.subtract(const Duration(days: 1));
  });

  tearDown(() => database.close());

  String nameOf(String id) =>
      ids.entries.where((entry) => entry.value == id).firstOrNull?.key ?? 'new';

  Future<Set<String>> unsent() async => {
    for (final row in await database.select(database.books).get())
      if (row.unsent) nameOf(row.id),
    for (final row in await database.select(database.piles).get())
      if (row.unsent) nameOf(row.id),
    for (final row in await database.select(database.exploreSwipes).get())
      if (row.unsent) 'swipe',
  };

  Future<int> newEvents() async => [
    for (final row in await database.select(database.statusEvents).get())
      if (row.unsent) row,
  ].length;

  Future<Map<String, int>> stamps() async => {
    for (final row in await database.select(database.books).get())
      nameOf(row.id): row.updatedAt,
    for (final row in await database.select(database.piles).get())
      nameOf(row.id): row.updatedAt,
  };

  final edits =
      <
        String,
        (Future<void> Function(String Function(String) id), Set<String>, int)
      >{
        'addBook': (
          (id) => books.addBook(const NewBook(title: 'New')),
          {'new'},
          1,
        ),
        'moveToPile': (
          (id) => books.moveToPile(id('dong'), id('trip')),
          {'dong'},
          0,
        ),
        'changeStatus': (
          (id) => books.changeStatus(id('dong'), BookStatus.reading),
          {'dong'},
          1,
        ),
        'markBought': ((id) => books.markBought(id('wish')), {'wish'}, 1),
        'readAgain': ((id) => books.readAgain(id('finished')), {'finished'}, 1),
        'rate': ((id) => books.rate(id('finished'), 5), {'finished'}, 0),
        'saveNotes': ((id) => books.saveNotes(id('dong'), 'Hi'), {'dong'}, 0),
        'setSpineColor': (
          (id) => books.setSpineColor(id('dong'), 0xFF112233),
          {'dong'},
          0,
        ),
        'setDimensions': (
          (id) => books.setDimensions(
            id('dong'),
            const BookDimensions(heightMm: 200, widthMm: 130, thicknessMm: 9),
          ),
          {'dong'},
          0,
        ),
        'setSpinePhoto': (
          (id) => books.setSpinePhoto(id('dong'), 'spine.png'),
          {'dong'},
          0,
        ),
        'setSpineFinish of a book': (
          (id) => books.setSpineFinish(id('dong'), SpineFinish.cloth),
          {'dong'},
          0,
        ),
        'setSpineFinish of a pile': (
          (id) => piles.setSpineFinish(id('trip'), SpineFinish.cloth),
          {'trip'},
          0,
        ),
        'setSizeClass': (
          (id) => books.setSizeClass(id('dong'), SizeClass.a5),
          {'dong'},
          0,
        ),
        'deleteWish': ((id) => books.deleteWish(id('wish')), {'wish'}, 0),
        'undoAdd': ((id) => books.undoAdd(id('other')), {'other'}, 0),
        'createPile': (
          (id) => piles.createPile('New', PileKind.wish),
          {'new'},
          0,
        ),
        'renamePile': (
          (id) => piles.renamePile(id('trip'), 'Beach'),
          {'trip'},
          0,
        ),
        'deletePile': (
          (id) => piles.deletePile(id('trip')),
          {'trip', 'packed'},
          0,
        ),
        'reorderPiles': (
          (id) => piles.reorderPiles([id('main'), id('trip'), id('wishlist')]),
          {'trip', 'wishlist'},
          0,
        ),
        'shuffle': ((id) => piles.shuffle(id('trip')), {'trip', 'packed'}, 0),
        'reorder': (
          (id) => piles.reorder(id('main'), [id('other'), id('dong')]),
          {'main', 'other', 'dong'},
          0,
        ),
        'record': (
          (id) => explore.record(
            const CatalogBook(title: 'Next'),
            SwipeDirection.want,
          ),
          {'swipe'},
          0,
        ),
        'takeBack': ((id) => explore.takeBack(swipe), {'swipe'}, 0),
      };

  for (final MapEntry(key: name, value: (edit, changed, events))
      in edits.entries) {
    test('$name queues what it changed, even with a slow clock', () async {
      final before = await stamps();
      await edit((name) => ids[name]!);

      expect(await unsent(), changed);
      expect(await newEvents(), events);
      final after = await stamps();
      for (final MapEntry(:key, :value) in before.entries) {
        expect(
          after[key],
          changed.contains(key) ? greaterThan(value) : value,
          reason: key,
        );
      }
    });
  }

  test('writing the same value again queues nothing', () async {
    await books.rate(ids['dong']!, null);
    await books.saveNotes(ids['dong']!, '  ');
    await piles.renamePile(ids['trip']!, 'Trip');
    await piles.resetOrder(ids['main']!);
    await piles.reorderPiles([ids['main']!, ids['wishlist']!, ids['trip']!]);
    expect(await unsent(), isEmpty);
  });

  test('a scattered pile stays on the device', () async {
    await piles.saveScatter(ids['trip']!, [
      ScatterPosition(bookId: ids['packed']!, x: 0.1, y: 0.2, angle: 0),
    ]);
    expect(await unsent(), isEmpty);
  });

  test('a deleted row is kept and never shown', () async {
    final wish = ids['wish']!;
    await books.deleteWish(wish);
    final row = await (database.select(
      database.books,
    )..where((b) => b.id.equals(wish))).getSingle();

    expect(row.deletedAt, clock.millisecondsSinceEpoch);
    expect(await books.getBook(wish), isNull);
    expect(await books.findDuplicate(title: 'wish'), isNull);
    expect(await books.countBooks(), 5);
    expect(await books.watchPile(Pile.defaultWishId).first, isEmpty);
    expect(await books.booksWithStatus({BookStatus.wish}), isEmpty);
  });

  test('a finished book of a deleted pile reads again into Main', () async {
    final packed = ids['packed']!;
    await books.changeStatus(packed, BookStatus.reading);
    await books.changeStatus(packed, BookStatus.dnf);
    await (database.update(database.piles)
          ..where((p) => p.id.equals(ids['trip']!)))
        .write(const PilesCompanion(deletedAt: Value(1)));

    final back = await books.changeStatus(packed, BookStatus.dong);
    expect(back.pileId, Pile.defaultId);
  });
}
