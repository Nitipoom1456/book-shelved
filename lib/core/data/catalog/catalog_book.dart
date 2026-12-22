import 'package:book_shelved/core/data/book_size.dart';
import 'package:equatable/equatable.dart';

class CatalogBook extends Equatable {
  const new({
    required this.title,
    this.subtitle,
    this.googleBooksId,
    this.authors = const [],
    this.pageCount,
    this.coverUrl,
    this.isbn,
    this.categories = const [],
    this.description,
    this.publishedYear,
    this.language,
    this.dimensions = BookDimensions.none,
  });

  factory fromJson(Map<String, Object?> json) => CatalogBook(
    title: json['title']! as String,
    subtitle: json['subtitle'] as String?,
    googleBooksId: json['googleBooksId'] as String?,
    authors: _strings(json['authors']),
    pageCount: json['pageCount'] as int?,
    coverUrl: json['coverUrl'] as String?,
    isbn: json['isbn'] as String?,
    categories: _strings(json['categories']),
    description: json['description'] as String?,
    publishedYear: json['publishedYear'] as int?,
    language: json['language'] as String?,
  );

  final String title;
  final String? subtitle;
  final String? googleBooksId;
  final List<String> authors;
  final int? pageCount;
  final String? coverUrl;
  final String? isbn;
  final List<String> categories;
  final String? description;
  final int? publishedYear;
  final String? language;
  final BookDimensions dimensions;

  bool get isThai => language == 'th';

  static List<String> _strings(Object? json) =>
      json is List<Object?> ? json.whereType<String>().toList() : const [];

  Map<String, Object?> toJson() => {
    'title': title,
    'subtitle': ?subtitle,
    'googleBooksId': ?googleBooksId,
    if (authors.isNotEmpty) 'authors': authors,
    'pageCount': ?pageCount,
    'coverUrl': ?coverUrl,
    'isbn': ?isbn,
    if (categories.isNotEmpty) 'categories': categories,
    'description': ?description,
    'publishedYear': ?publishedYear,
    'language': ?language,
  };

  CatalogBook copyWith({String? isbn, List<String>? categories}) => CatalogBook(
    title: title,
    subtitle: subtitle,
    googleBooksId: googleBooksId,
    authors: authors,
    pageCount: pageCount,
    coverUrl: coverUrl,
    isbn: isbn ?? this.isbn,
    categories: categories ?? this.categories,
    description: description,
    publishedYear: publishedYear,
    language: language,
    dimensions: dimensions,
  );

  @override
  List<Object?> get props => [
    title,
    subtitle,
    googleBooksId,
    authors,
    pageCount,
    coverUrl,
    isbn,
    categories,
    description,
    publishedYear,
    language,
    dimensions,
  ];
}
