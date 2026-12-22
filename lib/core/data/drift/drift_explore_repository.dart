import 'dart:convert';

import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/local_edits.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_repository.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:drift/drift.dart';

class DriftExploreRepository implements ExploreRepository {
  new(this._database, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const _genres = 'genres';
  static const _cards = 'cards';

  final AppDatabase _database;
  final DateTime Function() _now;

  $ExploreSwipesTable get _swipes => _database.exploreSwipes;
  $ExploreStashTable get _stash => _database.exploreStash;

  @override
  Future<List<ExploreSwipe>> swipes() async {
    final query = _database.select(_swipes)
      ..where((s) => s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.asc(s.at), (s) => OrderingTerm.asc(s.id)]);
    return [for (final row in await query.get()) _toSwipe(row)];
  }

  @override
  Future<ExploreSwipe> record(
    CatalogBook book,
    SwipeDirection direction, {
    String? reason,
  }) async => _toSwipe(
    await _database
        .into(_swipes)
        .insertReturning(
          ExploreSwipesCompanion.insert(
            id: newId(),
            bookKey: ExploreSwipe.keyOf(book),
            title: book.title,
            authors: book.authors,
            direction: direction,
            at: _now().toUtc(),
            reason: Value(reason),
          ),
        ),
  );

  @override
  Future<void> takeBack(String swipeId) =>
      (_database.update(
        _swipes,
      )..where((s) => s.id.equals(swipeId) & s.deletedAt.isNull())).write(
        ExploreSwipesCompanion(
          deletedAt: Value(_now().millisecondsSinceEpoch),
          unsent: const Value(true),
        ),
      );

  @override
  Future<Set<ExploreGenre>> genres() async {
    final names = ExploreGenre.values.asNameMap();
    return {
      for (final name in _decode(await _read(_genres).getSingleOrNull()))
        ?names[name],
    };
  }

  @override
  Future<void> saveGenres(Set<ExploreGenre> genres) =>
      _save(_genres, [for (final genre in genres) genre.name]);

  @override
  Future<List<CatalogBook>> savedCards() async =>
      _toCards(await _read(_cards).getSingleOrNull());

  @override
  Future<void> saveCards(List<CatalogBook> cards) =>
      _save(_cards, [for (final card in cards) card.toJson()]);

  @override
  Stream<Set<String>> watchSavedCovers() =>
      _read(_cards)
          .watchSingleOrNull()
          .map((row) => {for (final card in _toCards(row)) ?card.coverUrl});

  SimpleSelectStatement<$ExploreStashTable, StashRow> _read(String name) =>
      _database.select(_stash)..where((s) => s.name.equals(name));

  Future<void> _save(String name, List<Object?> value) => _database
      .into(_stash)
      .insertOnConflictUpdate(
        ExploreStashCompanion.insert(name: name, value: jsonEncode(value)),
      );

  static List<Object?> _decode(StashRow? row) =>
      row == null ? const [] : jsonDecode(row.value) as List<Object?>;

  static List<CatalogBook> _toCards(StashRow? row) => [
    for (final card in _decode(row))
      CatalogBook.fromJson(card! as Map<String, Object?>),
  ];

  static ExploreSwipe _toSwipe(SwipeRow row) => ExploreSwipe(
    id: row.id,
    bookKey: row.bookKey,
    title: row.title,
    authors: row.authors,
    direction: row.direction,
    at: row.at,
    reason: row.reason,
  );
}
