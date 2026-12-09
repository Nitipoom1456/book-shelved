import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:equatable/equatable.dart';

sealed class BookSearchState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

final class BookSearchIdle extends BookSearchState {
  const new();
}

final class BookSearchLoading extends BookSearchState {
  const new(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class BookSearchResults extends BookSearchState {
  const new(this.query, this.books);

  final String query;
  final List<CatalogBook> books;

  @override
  List<Object?> get props => [query, books];
}

final class BookSearchEmpty extends BookSearchState {
  const new(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class BookSearchError extends BookSearchState {
  const new(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
