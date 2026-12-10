import 'package:book_shelved/core/data/book.dart';

abstract interface class BookRepository {
  Stream<List<Book>> watchPile(String pileId);

  Stream<List<Book>> watchDesk();

  Future<Book?> getBook(String id);

  Future<Book> addBook(NewBook book);

  Future<Book> changeStatus(String bookId, BookStatus status);

  Future<int> countBooks();

  Future<Book> setSpineColor(String bookId, int argb);
}
