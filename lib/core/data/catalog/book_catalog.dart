import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:equatable/equatable.dart';

abstract interface class BookCatalog {
  Future<List<CatalogBook>> search(String query);

  Future<List<CatalogBook>> lookupIsbn(String isbn);

  Future<List<CatalogBook>> browse(BrowseQuery query);

  Future<CatalogBook?> volume(String googleBooksId);
}

class BrowseQuery extends Equatable {
  const new author(String this.author, {this.language, this.page = 0})
    : subject = null,
      word = null,
      shelf = null;

  const new subject(
    String this.subject, {
    this.word,
    this.shelf,
    this.language,
    this.page = 0,
  }) : author = null;

  final String? author;
  final String? subject;
  final String? word;
  final String? shelf;
  final String? language;
  final int page;

  @override
  List<Object?> get props => [author, subject, word, shelf, language, page];
}

class CatalogException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'CatalogException: $message';
}
