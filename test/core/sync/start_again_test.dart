import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_sync_server.dart';
import '../../helpers/sync_device.dart';

void main() {
  late FakeSyncServer server;
  late DateTime clock;
  late Device home;
  late Device away;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    server = FakeSyncServer();
    clock = DateTime.utc(2026, 6, 1, 9);
    home = Device(server, () => clock);
    away = Device(server, () => clock);
  });

  tearDown(() async {
    await home.close();
    await away.close();
  });

  Future<Book> add(Device device, String title) =>
      device.books.addBook(NewBook(title: title, pileId: Pile.defaultWishId));

  Future<void> forTwoHundredDays(Future<void> Function() atHome) async {
    clock = clock.add(const Duration(days: 1));
    await atHome();
    await home.run();
    clock = clock.add(const Duration(days: 199));
    server.purge();
  }

  Future<List<String>> pileNames(Device device) async => [
    for (final pile in await device.piles.watchPiles().first) pile.name,
  ];

  test('a device away for 200 days catches up and keeps its edits', () async {
    const card = CatalogBook(title: 'Card', isbn: '9780306406157');
    final trip = await home.piles.createPile('Trip', PileKind.wish);
    final gone = await add(home, 'Gone');
    final rated = await home.books.addBook(const NewBook(title: 'Rated'));
    final swipe = await home.explore.record(card, SwipeDirection.skip);
    await home.goals.setGoal(
      GoalPlan(kind: GoalKind.books, target: 1, dueOn: DateTime(2027)),
    );
    await home.run();
    await away.run();
    expect(await away.titles(), {'Gone', 'Rated'});
    expect(await away.goals.watchGoal().first, isNotNull);

    await forTwoHundredDays(() async {
      await home.books.deleteWish(gone.id);
      await home.piles.deletePile(trip.id);
      await home.explore.takeBack(swipe.id);
      await home.goals.removeGoal();
      await add(home, 'Bought at home');
    });
    await away.books.rate(rated.id, 5);
    await add(away, 'Bought on the way');

    expect(await away.run(), SyncStatus.synced);
    const all = {'Rated', 'Bought at home', 'Bought on the way'};
    expect(await away.titles(), all);
    expect((await away.books.getBook(rated.id))!.rating, 5);
    expect(await pileNames(away), ['Main', 'Wishlist']);
    expect(await away.explore.swipes(), isEmpty);
    expect(await away.goals.watchGoal().first, isNull);
    expect(await away.books.watchPile(Pile.defaultWishId).first, hasLength(2));

    await home.run();
    expect(await home.titles(), all);
    expect((await home.books.getBook(rated.id))!.rating, 5);

    server.calls.clear();
    expect(await away.run(), SyncStatus.synced);
    expect(server.calls.where((call) => call.contains('sync')), hasLength(5));
  });

  test('a connection that drops half-way starts the pull over', () async {
    final gone = await add(home, 'Gone');
    await home.run();
    await away.run();
    await forTwoHundredDays(() async {
      await home.books.deleteWish(gone.id);
      await home.run();
      for (var i = 0; i < 620; i++) {
        await add(home, 'Book $i');
      }
    });

    var pulls = 0;
    away.connection.before = (call) {
      if (call != 'GET /v1/sync/books') return;
      away.connection.online = ++pulls < 3;
    };
    expect(await away.run(), SyncStatus.offline);
    expect(await away.titles(), hasLength(501));

    away.connection
      ..before = null
      ..online = true;
    expect(await away.run(), SyncStatus.synced);
    expect(await away.titles(), hasLength(620));
    expect(await away.titles(), isNot(contains('Gone')));
  });

  test('a book the server refuses is not taken for a deleted one', () async {
    final gone = await add(home, 'Gone');
    await home.run();
    await away.run();
    await forTwoHundredDays(() => home.books.deleteWish(gone.id));

    await add(away, 'Refused');
    server.refuses = (_, row) => row['title'] == 'Refused';
    expect(await away.run(), SyncStatus.failed);
    expect(await away.titles(), {'Refused'});
  });

  test('a first pull cut off before a purge still ends complete', () async {
    for (var i = 0; i < 620; i++) {
      await add(home, 'Book $i');
    }
    final gone = await add(home, 'Gone');
    await home.run();
    var pulls = 0;
    away.connection.before = (call) {
      if (call != 'GET /v1/sync/books') return;
      away.connection.online = ++pulls < 2;
    };
    expect(await away.run(), SyncStatus.offline);
    away.connection
      ..before = null
      ..online = true;

    await forTwoHundredDays(() => home.books.deleteWish(gone.id));
    expect(await away.run(), SyncStatus.synced);
    expect(await away.titles(), await home.titles());
  });

  test('an edit made here brings a purged book back everywhere', () async {
    final book = await add(home, 'Second thoughts');
    await home.run();
    await away.run();
    await forTwoHundredDays(() => home.books.deleteWish(book.id));

    await away.books.markBought(book.id);
    await away.run();
    await home.run();

    for (final device in [home, away]) {
      expect((await device.books.getBook(book.id))!.status, BookStatus.dong);
    }
  });

  test('books put aside and the default piles stay', () async {
    server.refuses = (table, _) => table == 'piles';
    await add(home, 'Account');
    final gone = await add(home, 'Gone');
    await home.run();
    await add(away, 'Phone');
    await away.piles.createPile('Trip', PileKind.dong);
    await away.run();
    await away.sync.answer(merge: false);
    expect(await away.titles(), {'Account', 'Gone'});

    await forTwoHundredDays(() => home.books.deleteWish(gone.id));
    await away.run();
    expect(await away.titles(), {'Account'});
    expect(await pileNames(away), ['Main', 'Wishlist']);
    expect(await away.sync.watchAside().first, 1);

    await away.sync.bringBack();
    expect(await away.titles(), {'Account', 'Phone'});
    expect(await pileNames(away), contains('Trip'));
  });
}
