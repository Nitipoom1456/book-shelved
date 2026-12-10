import 'dart:math';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/drift/drift_pile_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftPileRepository repository;
  late DriftBookRepository books;
  late int ticks;
  final start = DateTime.utc(2026, 1, 1, 9);

  setUp(() {
    ticks = 0;
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftPileRepository(database, random: Random(7));
    books = DriftBookRepository(
      database,
      now: () => start.add(Duration(minutes: ticks++)),
    );
  });

  tearDown(() => database.close());

  Future<List<String>> addBooks(List<String> titles, {String? pileId}) async =>
      [
        for (final title in titles)
          (await books.addBook(NewBook(title: title, pileId: pileId))).id,
      ];

  Future<List<String>> stack([String pileId = Pile.defaultId]) async => [
    for (final book in await books.watchPile(pileId).first) book.id,
  ];

  Future<Pile> pile(String id) async =>
      (await repository.watchPiles().first).singleWhere((p) => p.id == id);

  ScatterPosition at(String bookId, double x) =>
      ScatterPosition(bookId: bookId, x: x, y: x * 2, angle: x / 10);

  group('default piles', () {
    test('a fresh database has Main and Wishlist, in that order', () async {
      final piles = await repository.watchPiles().first;

      expect(piles.map((p) => (p.id, p.name, p.kind, p.orderMode)), [
        (
          Pile.defaultId,
          AppDatabase.mainPileName,
          PileKind.dong,
          PileOrderMode.defaultOrder,
        ),
        (
          Pile.defaultWishId,
          AppDatabase.wishPileName,
          PileKind.wish,
          PileOrderMode.defaultOrder,
        ),
      ]);
    });

    test('getDefaultPile returns the dong pile unless asked', () async {
      expect((await repository.getDefaultPile()).id, Pile.defaultId);
      expect(
        (await repository.getDefaultPile(PileKind.wish)).id,
        Pile.defaultWishId,
      );
    });

    test('only scatter positions stay on the device', () {
      expect(database.localOnlyTables, {database.pileScatter});
    });
  });

  group('shuffle', () {
    test('switches to custom order and keeps every book', () async {
      final ids = await addBooks(['A', 'B', 'C', 'D', 'E']);

      await repository.shuffle(Pile.defaultId);

      expect((await pile(Pile.defaultId)).orderMode, PileOrderMode.custom);
      expect(await stack(), unorderedEquals(ids));
      expect([
        for (final id in ids) (await books.getBook(id))!.sortOrder,
      ], unorderedEquals([0, 1, 2, 3, 4]));
    });

    test('follows the injected random', () async {
      await addBooks(['A', 'B', 'C', 'D', 'E', 'F']);

      await repository.shuffle(Pile.defaultId);
      final first = await stack();
      await DriftPileRepository(
        database,
        random: Random(7),
      ).shuffle(Pile.defaultId);

      expect(await stack(), first);
    });

    test('leaves books on the desk alone', () async {
      final [reading, ..._] = await addBooks(['A', 'B']);
      await books.changeStatus(reading, BookStatus.reading);

      await repository.shuffle(Pile.defaultId);

      expect((await books.getBook(reading))!.sortOrder, isNull);
    });

    test('clears the scatter', () async {
      final ids = await addBooks(['A', 'B']);
      await repository.saveScatter(Pile.defaultId, [at(ids.first, 1)]);

      await repository.shuffle(Pile.defaultId);

      expect(await repository.watchScatter(Pile.defaultId).first, isEmpty);
    });

    test('shuffles a wish pile too', () async {
      final ids = await addBooks(['X', 'Y'], pileId: Pile.defaultWishId);

      await repository.shuffle(Pile.defaultWishId);

      expect(await stack(Pile.defaultWishId), unorderedEquals(ids));
      expect((await pile(Pile.defaultWishId)).orderMode, PileOrderMode.custom);
    });

    test('rejects a pile that does not exist', () async {
      await expectLater(
        repository.shuffle('missing'),
        throwsA(isA<PileNotFound>()),
      );
    });
  });

  group('reorder', () {
    test('stacks the books in the given top-first order', () async {
      final [a, b, c] = await addBooks(['A', 'B', 'C']);

      await repository.reorder(Pile.defaultId, [a, c, b]);

      expect(await stack(), [a, c, b]);
      expect((await pile(Pile.defaultId)).orderMode, PileOrderMode.custom);
    });

    test('keeps the scatter', () async {
      final [a, b] = await addBooks(['A', 'B']);
      await repository.saveScatter(Pile.defaultId, [at(a, 1)]);

      await repository.reorder(Pile.defaultId, [a, b]);

      expect(await repository.watchScatter(Pile.defaultId).first, [at(a, 1)]);
    });

    final wrongLists = <String, List<String> Function(List<String>)>{
      'a missing book': (ids) => ids.sublist(1),
      'an extra book': (ids) => [...ids, 'stranger'],
      'a duplicate in place of a book': (ids) => [ids[0], ids[0], ids[2]],
    };

    for (final MapEntry(key: name, value: wrong) in wrongLists.entries) {
      test('rejects a list with $name and changes nothing', () async {
        final ids = await addBooks(['A', 'B', 'C']);
        final before = await stack();

        await expectLater(
          repository.reorder(Pile.defaultId, wrong(ids)),
          throwsArgumentError,
        );
        expect(await stack(), before);
        expect(
          (await pile(Pile.defaultId)).orderMode,
          PileOrderMode.defaultOrder,
        );
      });
    }

    test('rejects a book that is on the desk', () async {
      final [a, b] = await addBooks(['A', 'B']);
      await books.changeStatus(a, BookStatus.reading);

      await expectLater(
        repository.reorder(Pile.defaultId, [a, b]),
        throwsArgumentError,
      );
    });

    test('rejects a pile that does not exist', () async {
      await expectLater(
        repository.reorder('missing', const []),
        throwsA(isA<PileNotFound>()),
      );
    });
  });

  group('resetOrder', () {
    test('goes back to dong age and forgets the custom order', () async {
      final [a, b, c] = await addBooks(['A', 'B', 'C']);
      await repository.reorder(Pile.defaultId, [a, b, c]);
      await repository.saveScatter(Pile.defaultId, [at(a, 1)]);

      await repository.resetOrder(Pile.defaultId);

      expect(await stack(), [c, b, a]);
      expect(
        (await pile(Pile.defaultId)).orderMode,
        PileOrderMode.defaultOrder,
      );
      expect([
        for (final id in [a, b, c]) (await books.getBook(id))!.sortOrder,
      ], everyElement(isNull));
      expect(await repository.watchScatter(Pile.defaultId).first, isEmpty);
    });

    test('rejects a pile that does not exist', () async {
      await expectLater(
        repository.resetOrder('missing'),
        throwsA(isA<PileNotFound>()),
      );
    });
  });

  group('scatter', () {
    test('saves and emits the positions of one pile', () async {
      final [a, b] = await addBooks(['A', 'B']);
      final [wish] = await addBooks(['W'], pileId: Pile.defaultWishId);
      await repository.saveScatter(Pile.defaultWishId, [at(wish, 9)]);

      await repository.saveScatter(Pile.defaultId, [at(a, 1), at(b, 2)]);

      expect(
        await repository.watchScatter(Pile.defaultId).first,
        unorderedEquals([at(a, 1), at(b, 2)]),
      );
      expect(await repository.watchScatter(Pile.defaultWishId).first, [
        at(wish, 9),
      ]);
    });

    test('a new save replaces the old one', () async {
      final [a, b] = await addBooks(['A', 'B']);
      await repository.saveScatter(Pile.defaultId, [at(a, 1), at(b, 2)]);

      await repository.saveScatter(Pile.defaultId, [at(b, 5)]);

      expect(await repository.watchScatter(Pile.defaultId).first, [at(b, 5)]);
    });

    test('keeps the order mode', () async {
      final [a, b] = await addBooks(['A', 'B']);
      await repository.reorder(Pile.defaultId, [a, b]);

      await repository.saveScatter(Pile.defaultId, [at(a, 1)]);

      expect((await pile(Pile.defaultId)).orderMode, PileOrderMode.custom);
      expect(await stack(), [a, b]);
    });

    test('clearScatter removes only that pile', () async {
      final [a] = await addBooks(['A']);
      final [wish] = await addBooks(['W'], pileId: Pile.defaultWishId);
      await repository.saveScatter(Pile.defaultId, [at(a, 1)]);
      await repository.saveScatter(Pile.defaultWishId, [at(wish, 2)]);

      await repository.clearScatter(Pile.defaultId);

      expect(await repository.watchScatter(Pile.defaultId).first, isEmpty);
      expect(await repository.watchScatter(Pile.defaultWishId).first, [
        at(wish, 2),
      ]);
    });

    test('rejects a book that is not stacked in the pile', () async {
      final [wish] = await addBooks(['W'], pileId: Pile.defaultWishId);

      await expectLater(
        repository.saveScatter(Pile.defaultId, [at(wish, 1)]),
        throwsArgumentError,
      );
    });

    test('rejects two positions for one book', () async {
      final [a] = await addBooks(['A']);

      await expectLater(
        repository.saveScatter(Pile.defaultId, [at(a, 1), at(a, 2)]),
        throwsArgumentError,
      );
    });

    test('emits again when the scatter changes', () async {
      final [a] = await addBooks(['A']);
      final emissions = repository.watchScatter(Pile.defaultId);
      final expectation = expectLater(
        emissions,
        emitsInOrder([
          isEmpty,
          [at(a, 1)],
          isEmpty,
        ]),
      );

      await pumpEventQueue();
      await repository.saveScatter(Pile.defaultId, [at(a, 1)]);
      await pumpEventQueue();
      await repository.clearScatter(Pile.defaultId);

      await expectation;
    });
  });
}
