import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/demo/demo_library.dart';

class DemoSeeder {
  const new(this._books);

  final BookRepository _books;

  Future<bool> seedIfEmpty() async {
    if (await _books.countBooks() > 0) return false;
    for (final entry in demoLibrary) {
      final book = await _books.addBook(entry.book);
      await _moveTo(book.id, entry.status);
    }
    return true;
  }

  Future<void> _moveTo(String id, BookStatus status) async {
    if (status == BookStatus.dong) return;
    await _books.changeStatus(id, BookStatus.reading);
    if (status == BookStatus.reading) return;
    await _books.changeStatus(id, status);
  }
}
