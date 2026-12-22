import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/isbn.dart';
import 'package:equatable/equatable.dart';

enum SwipeDirection { skip, want, have }

class ExploreSwipe extends Equatable {
  const new({
    required this.id,
    required this.bookKey,
    required this.title,
    required this.authors,
    required this.direction,
    required this.at,
    this.reason,
  });

  final String id;
  final String bookKey;
  final String title;
  final List<String> authors;
  final SwipeDirection direction;
  final DateTime at;
  final String? reason;

  static String keyOf(CatalogBook book) =>
      normalizeIsbn(book.isbn) ?? book.googleBooksId ?? book.title;

  @override
  List<Object?> get props => [
    id,
    bookKey,
    title,
    authors,
    direction,
    at,
    reason,
  ];
}
