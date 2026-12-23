import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_sync_server.dart';
import '../../helpers/sync_device.dart';

void main() {
  late FakeSyncServer server;
  late DateTime clock;
  late Device a;
  late Device b;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    server = FakeSyncServer();
    clock = DateTime.utc(2026, 12, 23, 9);
    a = Device(server, () => clock);
    b = Device(server, () => clock);
  });

  tearDown(() async {
    await a.close();
    await b.close();
  });

  void later() => clock = clock.add(const Duration(minutes: 1));

  test('a book with everything filled in reaches the other device', () async {
    final pile = await a.piles.createPile('Poetry', PileKind.dong);
    final added = await a.books.addBook(
      NewBook(
        title: 'ข้างหลังภาพ',
        authors: const ['ศรีบูรพา'],
        pileId: pile.id,
        pageCount: 192,
        coverUrl: 'https://covers.test/1.jpg',
        isbn: '9786161802479',
        googleBooksId: 'gb1',
        pricePaid: 199.5,
        purchasedAt: DateTime.utc(2026, 1, 2),
        spineColor: 0xFF336699,
        categories: const ['Fiction'],
        dimensions: const BookDimensions(
          heightMm: 210,
          widthMm: 145,
          thicknessMm: 12.5,
        ),
        sizeClass: SizeClass.a5,
      ),
    );
    later();
    await a.books.changeStatus(added.id, BookStatus.reading);
    later();
    await a.books.changeStatus(added.id, BookStatus.finished);
    await a.books.rate(added.id, 5);
    await a.books.saveNotes(added.id, 'อ่านซ้ำ');
    later();
    await a.books.readAgain(added.id);
    await a.books.moveToPile(added.id, pile.id);

    expect(await a.run(), SyncStatus.synced);
    expect(await b.run(), SyncStatus.synced);

    expect(await b.books.getBook(added.id), await a.books.getBook(added.id));
    expect(
      (await b.database.select(b.database.statusEvents).get()).length,
      (await a.database.select(a.database.statusEvents).get()).length,
    );
    expect((await b.piles.watchPiles().first).map((p) => p.name), [
      'Main',
      'Wishlist',
      'Poetry',
    ]);
  });

  test('finishes reach the other device and can be taken off again', () async {
    final pile = await a.piles.createPile('Poetry', PileKind.dong);
    final book = await a.books.addBook(NewBook(title: 'A', pileId: pile.id));
    Future<(SpineFinish?, SpineFinish?)> onB() async => (
      (await b.books.getBook(book.id))!.spineFinish,
      (await b.piles.watchPiles().first).last.spineFinish,
    );

    await a.books.setSpineFinish(book.id, SpineFinish.leather);
    await a.piles.setSpineFinish(pile.id, SpineFinish.foil);
    await a.run();
    await b.run();
    expect(await onB(), (SpineFinish.leather, SpineFinish.foil));

    later();
    await a.books.setSpineFinish(book.id, null);
    await a.piles.setSpineFinish(pile.id, SpineFinish.plain);
    await a.run();
    await b.run();
    expect(await onB(), (null, SpineFinish.plain));
  });

  test('a finish this version does not know is no finish', () async {
    final book = await a.books.addBook(const NewBook(title: 'A'));
    await a.run();
    server.rows('books').single['spineFinish'] = 'velvet';
    await b.run();

    expect((await b.books.getBook(book.id))!.spineFinish, isNull);
  });

  test('the later edit wins and nothing else is lost', () async {
    final shared = await a.books.addBook(const NewBook(title: 'Shared'));
    await a.run();
    await b.run();

    a.connection.online = false;
    later();
    await a.books.rate(shared.id, 2);
    final onlyA = await a.books.addBook(const NewBook(title: 'Only A'));
    expect(await a.run(), SyncStatus.offline);

    later();
    await b.books.rate(shared.id, 5);
    await b.books.addBook(const NewBook(title: 'Only B'));
    expect(await b.run(), SyncStatus.synced);

    a.connection.online = true;
    expect(await a.run(), SyncStatus.synced);
    expect(await b.run(), SyncStatus.synced);

    for (final device in [a, b]) {
      expect((await device.books.getBook(shared.id))!.rating, 5);
      expect(await device.titles(), {'Shared', 'Only A', 'Only B'});
      expect(await device.books.getBook(onlyA.id), isNotNull);
      expect(await device.unsent(), 0);
    }
  });

  test('the later edit wins when its device syncs last too', () async {
    final shared = await a.books.addBook(const NewBook(title: 'Shared'));
    await a.run();
    await b.run();
    later();
    await b.books.rate(shared.id, 1);
    later();
    await a.books.rate(shared.id, 4);

    await b.run();
    await a.run();
    await b.run();

    expect((await a.books.getBook(shared.id))!.rating, 4);
    expect((await b.books.getBook(shared.id))!.rating, 4);
  });

  test('an answer lost on the way duplicates nothing', () async {
    await a.books.addBook(const NewBook(title: 'Once'));
    a.connection.losesAnswerTo = (call) => call == 'POST /v1/sync/books';
    expect(await a.run(), SyncStatus.offline);
    expect(await a.unsent(), 1);

    a.connection.losesAnswerTo = (_) => false;
    expect(await a.run(), SyncStatus.synced);
    await b.run();

    expect(server.rows('books'), hasLength(1));
    expect(server.rows('status-events'), hasLength(1));
    expect(await b.titles(), {'Once'});
    expect(await a.unsent(), 0);
  });

  test('a connection that drops at any point loses nothing', () async {
    await a.run();
    for (var i = 0; i < 3; i++) {
      await b.books.addBook(NewBook(title: 'B$i'));
    }
    await b.run();
    for (var drop = 1; drop <= 6; drop++) {
      later();
      await a.books.addBook(NewBook(title: 'A$drop'));
      var calls = 0;
      a.connection.before = (_) => a.connection.online = ++calls < drop;
      expect(await a.run(), SyncStatus.offline);
    }
    a.connection
      ..before = null
      ..online = true;
    await a.run();
    await b.run();

    expect(await a.titles(), hasLength(9));
    expect(await b.titles(), await a.titles());
    expect(server.rows('books'), hasLength(9));
  });

  test('an edit made while its row is being sent is sent next', () async {
    final book = await a.books.addBook(const NewBook(title: 'Moving'));
    var edited = false;
    a.connection.before = (call) async {
      if (edited || call != 'POST /v1/sync/books') return;
      edited = true;
      later();
      await a.books.rate(book.id, 3);
    };
    await a.run();
    expect(await a.unsent(), 1);
    expect((await a.books.getBook(book.id))!.rating, 3);

    await a.run();
    expect(server.row('books', book.id)['rating'], 3);
  });

  test('a deleted wish disappears on the other device', () async {
    final wish = await a.books.addBook(
      const NewBook(title: 'Wish', pileId: Pile.defaultWishId),
    );
    await a.run();
    await b.run();
    expect(await b.titles(), {'Wish'});

    later();
    await a.books.deleteWish(wish.id);
    await a.run();
    await b.run();

    expect(await b.titles(), isEmpty);
    expect(await b.books.watchPile(Pile.defaultWishId).first, isEmpty);
  });

  test('a pile deleted here keeps the book added to it there', () async {
    final pile = await a.piles.createPile('Trip', PileKind.dong);
    await a.run();
    await b.run();

    later();
    final book = await b.books.addBook(NewBook(title: 'Late', pileId: pile.id));
    later();
    await a.piles.deletePile(pile.id);
    await a.run();
    await b.run();
    await a.run();

    for (final device in [a, b]) {
      expect(
        [
          for (final book in await device.books.watchPile(Pile.defaultId).first)
            book.id,
        ],
        [book.id],
      );
      expect(await device.piles.watchStackCounts().first, {Pile.defaultId: 1});
    }
  });

  test('a book waits in the default pile until its own pile arrives', () async {
    final pile = await a.piles.createPile('Late pile', PileKind.dong);
    final book = await a.books.addBook(
      NewBook(title: 'Early', pileId: pile.id),
    );
    server.refuses = (table, _) => table == 'piles';
    await a.run();
    await b.run();
    expect((await b.books.getBook(book.id))!.pileId, Pile.defaultId);

    final moves = b.books.watchBook(book.id).map((book) => book?.pileId);
    final seen = expectLater(moves, emitsThrough(pile.id));
    server.refuses = (_, _) => false;
    await a.run();
    await b.run();
    await seen;
  });

  test('swipes travel, and one taken back stays taken back', () async {
    const card = CatalogBook(title: 'Card', isbn: '9780306406157');
    final kept = await a.explore.record(card, SwipeDirection.want);
    final undone = await a.explore.record(card, SwipeDirection.skip);
    await a.run();
    await b.run();
    expect(await b.explore.swipes(), await a.explore.swipes());

    await b.explore.takeBack(undone.id);
    await b.run();
    await a.run();
    expect([for (final swipe in await a.explore.swipes()) swipe.id], [kept.id]);
  });

  test('a scattered pile loses only the books that left it', () async {
    final stays = await a.books.addBook(const NewBook(title: 'Stays'));
    final leaves = await a.books.addBook(const NewBook(title: 'Leaves'));
    await a.run();
    await b.run();
    await b.piles.saveScatter(Pile.defaultId, [
      for (final id in [stays.id, leaves.id])
        ScatterPosition(bookId: id, x: 0.5, y: 0.5, angle: 0),
    ]);

    later();
    await a.books.changeStatus(leaves.id, BookStatus.reading);
    await a.run();
    await b.run();

    final scatter = await b.piles.watchScatter(Pile.defaultId).first;
    expect([for (final position in scatter) position.bookId], [stays.id]);
  });

  test('a cover color never beats an edit made elsewhere', () async {
    final book = await a.books.addBook(const NewBook(title: 'Color'));
    await a.run();
    await b.run();
    later();
    await a.books.rate(book.id, 4);
    later();
    await b.books.setSpineColor(book.id, 0xFF112233);
    await b.run();
    await a.run();
    await b.run();

    expect((await b.books.getBook(book.id))!.rating, 4);
    expect((await b.books.getBook(book.id))!.spineColor, 0xFF112233);
  });

  test('a refused row is named as a failure and holds nothing back', () async {
    for (var i = 0; i < 9; i++) {
      await a.books.addBook(NewBook(title: i == 4 ? 'Bad' : 'Good $i'));
    }
    server.refuses = (_, row) => row['title'] == 'Bad';
    expect(await a.run(), SyncStatus.failed);
    expect(server.rows('books'), hasLength(8));
    expect(server.rows('status-events'), hasLength(9));
    expect(await a.titles(), contains('Bad'));

    server.refuses = (_, _) => false;
    expect(await a.run(), SyncStatus.synced);
    expect(server.rows('books'), hasLength(9));
  });

  test('a server that refuses everything is not asked row by row', () async {
    for (var i = 0; i < 200; i++) {
      await a.books.addBook(NewBook(title: 'Book $i'));
    }
    server.refuses = (table, _) => table == 'books';
    expect(await a.run(), SyncStatus.failed);
    expect(server.calls.length, lessThan(50));
  });

  test('a large library goes up and comes down in pages', () async {
    for (var i = 0; i < 620; i++) {
      await a.books.addBook(NewBook(title: 'Book $i'));
    }
    expect(await a.run(), SyncStatus.synced);
    expect(server.calls.where((c) => c == 'POST /v1/sync/books').length, 4);
    server.calls.clear();
    expect(await b.run(), SyncStatus.synced);
    expect(server.calls.where((c) => c == 'GET /v1/sync/books').length, 2);
    expect(await b.titles(), hasLength(620));
  });

  test('a second sync sends and changes nothing', () async {
    await a.books.addBook(const NewBook(title: 'Quiet'));
    await a.run();
    await b.run();
    await a.run();
    server.calls.clear();
    var emitted = 0;
    final watching = a.books.watchLibrary().listen((_) => emitted++);
    await pumpEventQueue();
    emitted = 0;
    await a.run();
    await pumpEventQueue();
    await watching.cancel();

    expect(server.calls.where((call) => call.startsWith('POST')), isEmpty);
    expect(emitted, 0);
  });

  test('a new account gets the whole library', () async {
    await a.books.addBook(const NewBook(title: 'Mine'));
    await a.run();

    final other = FakeSyncServer();
    final sync = a.signedInTo(other);
    await sync.syncNow();
    await sync.close();

    expect(other.rows('books'), hasLength(1));
    expect(other.rows('piles'), hasLength(2));
  });

  group('a device with its own books signs in to an account with books', () {
    late Pile trip;
    late Book mine;

    setUp(() async {
      await a.books.addBook(const NewBook(title: 'Account'));
      await a.piles.renamePile(Pile.defaultId, 'Home');
      await a.run();
      later();
      trip = await b.piles.createPile('Trip', PileKind.dong);
      await b.piles.renamePile(Pile.defaultId, 'Phone');
      mine = await b.books.addBook(NewBook(title: 'Phone', pileId: trip.id));
      await b.explore.record(
        const CatalogBook(title: 'Card', isbn: '9780306406157'),
        SwipeDirection.skip,
      );
      server.calls.clear();
    });

    Future<List<String>> pileNames(Device device) async => [
      for (final pile in await device.piles.watchPiles().first) pile.name,
    ];

    test('nothing moves until the question is answered', () async {
      expect(await b.run(), SyncStatus.waiting);
      expect(await b.run(), SyncStatus.waiting);

      expect(server.calls.toSet(), {'GET /v1/sync/books'});
      expect(await b.titles(), {'Phone'});
      expect(b.sync.moveIn, isNull);
    });

    test('Merge puts both libraries in both places', () async {
      await b.run();
      await b.sync.answer(merge: true);
      await a.run();

      expect(b.sync.status, SyncStatus.synced);
      expect(b.sync.moveIn!.sent, b.sync.moveIn!.total);
      for (final device in [a, b]) {
        expect(await device.titles(), {'Account', 'Phone'});
        expect(await pileNames(device), ['Phone', 'Wishlist', 'Trip']);
      }
      expect(await a.explore.swipes(), hasLength(1));
    });

    test('Keep account only sends nothing and hides, not deletes', () async {
      await b.run();
      await b.sync.answer(merge: false);

      expect(b.sync.status, SyncStatus.synced);
      expect(b.sync.moveIn, isNull);
      expect(server.calls.where((call) => call.startsWith('POST')), isEmpty);
      expect(await b.titles(), {'Account'});
      expect(await pileNames(b), ['Home', 'Wishlist']);
      expect(await b.sync.watchAside().first, 1);
      expect(await b.database.select(b.database.books).get(), hasLength(2));
    });

    test('an answer given offline holds', () async {
      await b.run();
      b.connection.online = false;
      await b.sync.answer(merge: false);
      expect(b.sync.status, SyncStatus.offline);
      expect(await b.titles(), isEmpty);

      b.connection.online = true;
      expect(await b.run(), SyncStatus.synced);
      expect(await b.titles(), {'Account'});
    });

    test('bringing the books back sends them too', () async {
      await b.run();
      await b.sync.answer(merge: false);
      await b.sync.bringBack();

      expect(await b.sync.watchAside().first, 0);
      expect(await b.titles(), {'Account', 'Phone'});
      expect((await b.books.getBook(mine.id))!.pileId, trip.id);

      await b.run();
      await a.run();
      expect(await a.titles(), {'Account', 'Phone'});
      expect(server.rows('status-events'), hasLength(2));
      expect(server.rows('explore-swipes'), hasLength(1));
    });

    test('books put aside stay out of the next account too', () async {
      await b.run();
      await b.sync.answer(merge: false);
      final other = FakeSyncServer();
      final sync = b.signedInTo(other);
      await sync.syncNow();
      await sync.close();

      expect(
        [for (final book in other.rows('books')) book['title']],
        ['Account'],
      );
      expect(other.rows('status-events'), hasLength(1));
      expect(
        [for (final pile in other.rows('piles')) pile['name']],
        ['Home', 'Wishlist'],
      );
    });

    test('photos of books put aside are still in use', () async {
      await b.books.setSpinePhoto(mine.id, 'spine.png');
      await b.run();
      await b.sync.answer(merge: false);

      expect(await b.books.spinePhotos(), {'spine.png'});
    });
  });

  test('a book put aside returns when its account does, edits kept', () async {
    final same = await a.books.addBook(const NewBook(title: 'Same'));
    final edited = await a.books.addBook(const NewBook(title: 'Edited'));
    await a.run();
    later();
    await a.books.rate(edited.id, 5);

    final other = FakeSyncServer();
    final helper = Device(other, () => clock);
    addTearDown(helper.close);
    await helper.books.addBook(const NewBook(title: 'Other'));
    await helper.run();
    final sync = a.signedInTo(other);
    await sync.syncNow();
    await sync.answer(merge: false);
    await sync.close();
    expect(await a.titles(), {'Other'});

    a.auth.user = const Account(
      id: 'reader',
      providers: {SignInProvider.google},
    );
    expect(await a.run(), SyncStatus.waiting);
    await a.sync.answer(merge: false);
    await a.run();

    expect(await a.titles(), {'Same', 'Edited'});
    expect(await a.books.getBook(same.id), isNotNull);
    expect(server.row('books', edited.id)['rating'], 5);
  });

  test('an account whose books are all deleted asks nothing', () async {
    final wish = await a.books.addBook(
      const NewBook(title: 'Wish', pileId: Pile.defaultWishId),
    );
    await a.run();
    later();
    await a.books.deleteWish(wish.id);
    await a.run();

    await b.books.addBook(const NewBook(title: 'Mine'));
    expect(await b.run(), SyncStatus.synced);
    expect(b.sync.moveIn, isNotNull);
  });

  test('an interrupted first upload goes on after a restart', () async {
    for (var i = 0; i < 450; i++) {
      await a.books.addBook(NewBook(title: 'Book $i'));
    }
    var posts = 0;
    a.connection.before = (call) {
      if (call != 'POST /v1/sync/books') return;
      a.connection.online = ++posts < 2;
    };
    expect(await a.run(), SyncStatus.offline);
    expect(a.sync.moveIn, (sent: 202, total: 902));
    expect(await a.unsent(), 250);

    a.connection
      ..before = null
      ..online = true;
    server.calls.clear();
    final restarted = a.signedInTo(server, as: 'reader');
    await restarted.syncNow();
    await restarted.close();

    expect(restarted.status, SyncStatus.synced);
    expect(server.calls.where((c) => c == 'POST /v1/sync/books').length, 2);
    expect(server.rows('books'), hasLength(450));
    expect(await a.titles(), hasLength(450));
  });

  test('signing out in the middle stops before the next request', () async {
    await a.books.addBook(const NewBook(title: 'Mine'));
    a.connection.before = (call) {
      if (call == 'GET /v1/sync/piles') a.auth.show(null);
    };
    expect(await a.run(), SyncStatus.off);
    expect(server.calls, [
      'GET /v1/sync/books',
      'POST /v1/sync/piles',
      'GET /v1/sync/piles',
    ]);
    expect(await a.unsent(), 1);
  });

  test('a free account is told and stays signed in', () async {
    server.paid = false;
    expect(await a.run(), SyncStatus.failed);
    expect(a.auth.user, isNotNull);
  });

  test('without sync in the plan nothing leaves the device', () async {
    a.entitlements.setForDevelopment(Entitlement.free);
    await a.books.addBook(const NewBook(title: 'Private'));
    expect(await a.run(), SyncStatus.off);
    expect(server.calls, isEmpty);
  });

  group('goals', () {
    final plan = GoalPlan(
      kind: GoalKind.height,
      target: 40,
      dueOn: DateTime(2027, 6, 30),
    );

    test('a goal reaches the other device, and so does removing it', () async {
      await a.goals.setGoal(plan);
      expect(await a.run(), SyncStatus.synced);
      expect(server.rows('goals').single, containsPair('dueOn', '2027-06-30'));
      expect(
        server.rows('goals').single,
        containsPair('targetKind', 'height_cm'),
      );
      expect(await b.run(), SyncStatus.synced);
      expect((await b.goals.watchGoal().first)?.plan, plan);

      await b.goals.removeGoal();
      await b.run();
      await a.run();
      expect(await a.goals.watchGoal().first, isNull);
    });

    test('an account that synced before goals existed gets them', () async {
      await b.books.addBook(const NewBook(title: 'Mine'));
      expect(await b.run(), SyncStatus.synced);
      await (b.database.delete(
        b.database.syncState,
      )..where((s) => s.name.equals('cursor/goals'))).go();
      await a.goals.setGoal(plan);
      await a.run();
      server.calls.clear();

      expect(await b.run(), SyncStatus.synced);
      expect(server.calls.where((call) => call.startsWith('POST')), isEmpty);
      expect((await b.goals.watchGoal().first)?.plan, plan);
    });

    test('is put aside with the books, and comes back with them', () async {
      await a.books.addBook(const NewBook(title: 'Account'));
      await a.run();
      await b.books.addBook(const NewBook(title: 'Phone'));
      await b.goals.setGoal(plan);
      expect(await b.run(), SyncStatus.waiting);

      await b.sync.answer(merge: false);
      expect(await b.goals.watchGoal().first, isNull);
      expect(server.rows('goals'), isEmpty);

      await b.sync.bringBack();
      expect((await b.goals.watchGoal().first)?.plan, plan);
      await b.run();
      expect(server.rows('goals'), hasLength(1));
    });
  });
}
