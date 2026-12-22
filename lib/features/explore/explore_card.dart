import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:equatable/equatable.dart';

sealed class ExploreReason extends Equatable {
  const new();

  String get name;
}

class RatedReason extends ExploreReason {
  const new(this.title, this.stars);

  final String title;
  final int stars;

  @override
  String get name => 'rated';

  @override
  List<Object?> get props => [title, stars];
}

class SimilarReason extends ExploreReason {
  const new(this.title);

  final String title;

  @override
  String get name => 'similar';

  @override
  List<Object?> get props => [title];
}

class GenreReason extends ExploreReason {
  const new(this.genre);

  final ExploreGenre genre;

  @override
  String get name => 'genre';

  @override
  List<Object?> get props => [genre];
}

class FavouriteReason extends ExploreReason {
  const new();

  @override
  String get name => 'favourite';

  @override
  List<Object?> get props => const [];
}

class ExploreCard extends Equatable {
  const new({required this.book, required this.reason});

  final CatalogBook book;
  final ExploreReason reason;

  String get key => ExploreSwipe.keyOf(book);

  Book get preview => Book(
    id: key,
    title: book.title,
    authors: book.authors,
    status: BookStatus.wish,
    pileId: Pile.defaultWishId,
    addedAt: DateTime.utc(0),
    coverUrl: book.coverUrl,
    pageCount: book.pageCount,
  );

  @override
  List<Object?> get props => [book, reason];
}
