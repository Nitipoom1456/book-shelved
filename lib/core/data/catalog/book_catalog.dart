import 'package:book_shelved/core/data/catalog/catalog_book.dart';

abstract interface class BookCatalog {
  Future<List<CatalogBook>> search(String query);

  Future<List<CatalogBook>> lookupIsbn(String isbn);
}

class CatalogException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'CatalogException: $message';
}
