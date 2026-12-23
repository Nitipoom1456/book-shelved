import 'dart:math';

import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/local_edits.dart';
import 'package:book_shelved/core/data/drift/pile_queries.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:drift/drift.dart';

class DriftPileRepository implements PileRepository {
  new(this._database, {Random? random, this._now = DateTime.now})
    : _random = random ?? Random();

  final AppDatabase _database;
  final Random _random;
  final DateTime Function() _now;

  $PilesTable get _piles => _database.piles;
  $BooksTable get _books => _database.books;

  @override
  Stream<List<Pile>> watchPiles() {
    final query = _database.select(_piles)
      ..where((_) => _database.isLivePile)
      ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]);
    return query.watch().map((rows) => rows.map(_toPile).toList());
  }

  @override
  Future<Pile> getDefaultPile([PileKind kind = PileKind.dong]) async {
    final query = _database.select(_piles)
      ..where((p) => p.id.equals(kind.defaultPileId));
    return _toPile(await query.getSingle());
  }

  @override
  Stream<Map<String, int>> watchStackCounts() {
    final pile = _database.pileOfBook;
    final count = _books.id.count();
    final query = _database.selectOnly(_books)
      ..addColumns([pile, count])
      ..where(_database.isStacked)
      ..groupBy([pile]);
    return query.watch().map(
      (rows) => {for (final row in rows) row.read(pile)!: row.read(count)!},
    );
  }

  @override
  Future<Pile> createPile(String name, PileKind kind) {
    final trimmed = _requireName(name);
    final id = newId();
    final now = _now();
    return _database.transaction(() async {
      final highest = _piles.sortOrder.max();
      final last =
          await (_database.selectOnly(_piles)
                ..addColumns([highest])
                ..where(_database.isLivePile))
              .map((row) => row.read(highest))
              .getSingle();
      await _database
          .into(_piles)
          .insert(
            PilesCompanion.insert(
              id: id,
              name: trimmed,
              sortOrder: (last ?? -1) + 1,
              createdAt: now.toUtc(),
              updatedAt: Value(now.millisecondsSinceEpoch),
              kind: Value(kind),
            ),
          );
      return _toPile((await _database.findPile(id))!);
    });
  }

  @override
  Future<void> renamePile(String pileId, String name) {
    final trimmed = _requireName(name);
    return _database.transaction(() async {
      await _requirePile(pileId);
      await _editPile(pileId, PilesCompanion(name: Value(trimmed)));
    });
  }

  @override
  Future<void> setSpineFinish(String pileId, SpineFinish? finish) =>
      _database.transaction(() async {
        await _requirePile(pileId);
        await _editPile(pileId, PilesCompanion(spineFinish: Value(finish)));
      });

  @override
  Future<void> deletePile(String pileId) {
    return _database.transaction(() async {
      final row = await _database.findPile(pileId);
      if (row == null) throw PileNotFound(pileId);
      final pile = _toPile(row);
      if (pile.isDefault) throw DefaultPileUndeletable(pileId);
      final target = (await _database.findPile(pile.kind.defaultPileId))!;
      await _database.deleteScatterOfPile(pileId);
      final moving = await _database
          .liveBooks(
            where: _database.pileOfBook.equals(pileId),
            orderBy: [OrderingTerm.asc(_books.sortOrder)],
          )
          .get();
      for (final book in moving) {
        await _editBooks(
          _books.id.equals(book.id),
          BooksCompanion(
            pileId: Value(target.id),
            sortOrder: Value(
              target.orderMode == PileOrderMode.custom
                  ? await _database.nextTopSortOrder(target.id)
                  : null,
            ),
          ),
        );
      }
      await _editPile(
        pileId,
        PilesCompanion(deletedAt: Value(_now().millisecondsSinceEpoch)),
      );
    });
  }

  @override
  Future<void> reorderPiles(List<String> pileIds) {
    return _database.transaction(() async {
      final all = await (_database.select(
        _piles,
      )..where((_) => _database.isLivePile)).get();
      if (!_isExactly(pileIds, {for (final pile in all) pile.id})) {
        throw ArgumentError.value(
          pileIds,
          'pileIds',
          'must list every pile exactly once',
        );
      }
      for (final (index, id) in pileIds.indexed) {
        await _editPile(id, PilesCompanion(sortOrder: Value(index)));
      }
    });
  }

  @override
  Future<void> shuffle(String pileId) {
    return _database.transaction(() async {
      await _requirePile(pileId);
      final ids = (await _database.stackedBookIds(pileId))
        ..sort()
        ..shuffle(_random);
      await _writeOrder(pileId, ids);
      await _database.deleteScatterOfPile(pileId);
    });
  }

  @override
  Future<void> resetOrder(String pileId) {
    return _database.transaction(() async {
      await _requirePile(pileId);
      await _setOrderMode(pileId, PileOrderMode.defaultOrder);
      await _editBooks(
        _database.pileOfBook.equals(pileId) & _database.isLiveBook,
        const BooksCompanion(sortOrder: Value(null)),
      );
      await _database.deleteScatterOfPile(pileId);
    });
  }

  @override
  Future<void> reorder(String pileId, List<String> bookIdsTopFirst) {
    return _database.transaction(() async {
      await _requirePile(pileId);
      final stacked = (await _database.stackedBookIds(pileId)).toSet();
      if (!_isExactly(bookIdsTopFirst, stacked)) {
        throw ArgumentError.value(
          bookIdsTopFirst,
          'bookIdsTopFirst',
          'must list every book stacked in $pileId exactly once',
        );
      }
      await _writeOrder(pileId, bookIdsTopFirst);
    });
  }

  @override
  Stream<List<ScatterPosition>> watchScatter(String pileId) {
    final query = _database.select(_database.pileScatter)
      ..where((s) => s.pileId.equals(pileId))
      ..orderBy([(s) => OrderingTerm.asc(s.bookId)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          ScatterPosition(
            bookId: row.bookId,
            x: row.x,
            y: row.y,
            angle: row.angle,
          ),
      ],
    );
  }

  @override
  Future<void> saveScatter(String pileId, List<ScatterPosition> positions) {
    return _database.transaction(() async {
      await _requirePile(pileId);
      final stacked = (await _database.stackedBookIds(pileId)).toSet();
      final ids = [for (final position in positions) position.bookId];
      if (ids.toSet().length != ids.length || !stacked.containsAll(ids)) {
        throw ArgumentError.value(
          positions,
          'positions',
          'must hold at most one position per book stacked in $pileId',
        );
      }
      await _database.deleteScatterOfPile(pileId);
      await _database.batch(
        (batch) => batch.insertAll(_database.pileScatter, [
          for (final position in positions)
            PileScatterCompanion.insert(
              pileId: pileId,
              bookId: position.bookId,
              x: position.x,
              y: position.y,
              angle: position.angle,
            ),
        ]),
      );
    });
  }

  @override
  Future<void> clearScatter(String pileId) =>
      _database.deleteScatterOfPile(pileId);

  static String _requireName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be blank');
    }
    return trimmed;
  }

  Future<void> _requirePile(String pileId) async {
    if (await _database.findPile(pileId) == null) throw PileNotFound(pileId);
  }

  bool _isExactly(List<String> ids, Set<String> expected) =>
      ids.length == expected.length && ids.toSet().containsAll(expected);

  Future<void> _writeOrder(String pileId, List<String> bookIdsTopFirst) async {
    final top = bookIdsTopFirst.length - 1;
    for (final (index, bookId) in bookIdsTopFirst.indexed) {
      await _editBooks(
        _books.id.equals(bookId),
        BooksCompanion(sortOrder: Value(top - index)),
      );
    }
    await _setOrderMode(pileId, PileOrderMode.custom);
  }

  Future<void> _setOrderMode(String pileId, PileOrderMode mode) =>
      _editPile(pileId, PilesCompanion(orderMode: Value(mode)));

  Future<void> _editPile(String pileId, PilesCompanion change) =>
      _database.edit(_piles, _piles.id.equals(pileId), change, at: _now());

  Future<void> _editBooks(Expression<bool> which, BooksCompanion change) =>
      _database.edit(_books, which, change, at: _now());

  Pile _toPile(PileRow row) => Pile(
    id: row.id,
    name: row.name,
    sortOrder: row.sortOrder,
    createdAt: row.createdAt,
    kind: row.kind,
    orderMode: row.orderMode,
    spineFinish: row.spineFinish,
  );
}
