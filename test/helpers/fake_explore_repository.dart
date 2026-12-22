import 'dart:async';

import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_repository.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';

class FakeExploreRepository implements ExploreRepository {
  DateTime Function() now = DateTime.now;
  final history = <ExploreSwipe>[];
  Set<ExploreGenre> picked = {};
  List<CatalogBook> cards = [];
  int _ids = 0;
  final _covers = StreamController<Set<String>>.broadcast();

  @override
  Future<List<ExploreSwipe>> swipes() async => [...history];

  @override
  Future<ExploreSwipe> record(
    CatalogBook book,
    SwipeDirection direction, {
    String? reason,
  }) async {
    final swipe = ExploreSwipe(
      id: 'swipe-${_ids++}',
      bookKey: ExploreSwipe.keyOf(book),
      title: book.title,
      authors: book.authors,
      direction: direction,
      at: now(),
      reason: reason,
    );
    history.add(swipe);
    return swipe;
  }

  @override
  Future<void> takeBack(String swipeId) async =>
      history.removeWhere((swipe) => swipe.id == swipeId);

  @override
  Future<Set<ExploreGenre>> genres() async => picked;

  @override
  Future<void> saveGenres(Set<ExploreGenre> genres) async => picked = genres;

  @override
  Future<List<CatalogBook>> savedCards() async => [...cards];

  @override
  Future<void> saveCards(List<CatalogBook> cards) async {
    this.cards = [...cards];
    _covers.add({for (final card in cards) ?card.coverUrl});
  }

  @override
  Stream<Set<String>> watchSavedCovers() => _covers.stream;
}
