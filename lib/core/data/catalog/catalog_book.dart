import 'package:equatable/equatable.dart';

class CatalogBook extends Equatable {
  const new({
    required this.googleBooksId,
    required this.title,
    this.authors = const [],
    this.pageCount,
    this.coverUrl,
    this.isbn,
  });

  final String googleBooksId;
  final String title;
  final List<String> authors;
  final int? pageCount;
  final String? coverUrl;
  final String? isbn;

  @override
  List<Object?> get props => [
    googleBooksId,
    title,
    authors,
    pageCount,
    coverUrl,
    isbn,
  ];
}
