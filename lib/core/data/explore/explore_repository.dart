import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';

abstract interface class ExploreRepository {
  Future<List<ExploreSwipe>> swipes();

  Future<ExploreSwipe> record(
    CatalogBook book,
    SwipeDirection direction, {
    String? reason,
  });

  Future<void> takeBack(String swipeId);

  Future<Set<ExploreGenre>> genres();

  Future<void> saveGenres(Set<ExploreGenre> genres);

  Future<List<CatalogBook>> savedCards();

  Future<void> saveCards(List<CatalogBook> cards);

  Stream<Set<String>> watchSavedCovers();
}
