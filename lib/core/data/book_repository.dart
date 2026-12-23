import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/spine_finish.dart';

abstract interface class BookRepository {
  Stream<List<Book>> watchPile(String pileId);

  Stream<List<Book>> watchDesk();

  Stream<List<Book>> watchShelf();

  Stream<Book?> watchBook(String id);

  Stream<void> watchLibrary();

  Stream<List<Book>> watchUnread({DateTime? at});

  Stream<Set<String>> watchCoverUrls();

  Future<Book?> getBook(String id);

  Future<Book?> findDuplicate({
    String? isbn,
    String? title,
    List<String> authors = const [],
  });

  Future<Book> addBook(NewBook book);

  Future<Book> changeStatus(String bookId, BookStatus status);

  Future<Book> markBought(
    String bookId, {
    double? price,
    DateTime? purchasedAt,
    String? targetPileId,
  });

  Future<Book> readAgain(String bookId);

  Future<void> deleteWish(String bookId);

  Future<void> undoAdd(String bookId);

  Future<Book> moveToPile(String bookId, String pileId);

  Future<Book> rate(String bookId, int? rating);

  Future<Book> saveNotes(String bookId, String? notes);

  Future<int> countBooks();

  Future<List<Book>> booksWithStatus(Set<BookStatus> statuses);

  Future<Book> setSpineColor(String bookId, int argb);

  Future<Book> setDimensions(String bookId, BookDimensions dimensions);

  Future<Book> setSizeClass(String bookId, SizeClass? sizeClass);

  Future<Book> setSpinePhoto(String bookId, String? photo);

  Future<Book> setSpineFinish(String bookId, SpineFinish? finish);

  Future<Set<String>> spinePhotos();

  Future<Set<String>> coverPhotos();
}
