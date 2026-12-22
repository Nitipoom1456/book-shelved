import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';

extension MeasureBook on BookCatalog {
  Future<BookDimensions?> dimensionsOf(String googleBooksId) async {
    try {
      return (await volume(googleBooksId))?.dimensions;
    } on CatalogException {
      return null;
    }
  }

  Future<void> measure(Book book, BookRepository books) async {
    final id = book.googleBooksId;
    if (id == null || !book.dimensions.isEmpty) return;
    final dimensions = await dimensionsOf(id);
    if (dimensions == null || dimensions.isEmpty) return;
    await books.setDimensions(book.id, dimensions);
  }
}
