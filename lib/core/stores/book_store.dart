import 'package:book_shelved/core/data/book.dart';
import 'package:equatable/equatable.dart';

enum StoreRegion { thailand, global }

class BookStore extends Equatable {
  const new({
    required this.id,
    required this.name,
    required this.region,
    required this.textUrl,
    this.isbnUrl,
    this.affiliateUrl,
  });

  factory fromJson(Map<String, Object?> json) => BookStore(
    id: json['id']! as String,
    name: json['name']! as String,
    region: StoreRegion.values.byName(json['region']! as String),
    textUrl: json['textUrl']! as String,
    isbnUrl: json['isbnUrl'] as String?,
    affiliateUrl: json['affiliateUrl'] as String?,
  );

  final String id;
  final String name;
  final StoreRegion region;
  final String textUrl;
  final String? isbnUrl;
  final String? affiliateUrl;

  static final _slot = RegExp(r'\{(isbn|title|author)\}');
  static final _danglingSpace = RegExp(r'(%20)+(?=&|$)');
  static final _amazonTag = RegExp(r'^https://www\.amazon\..*[?&]tag=');

  bool get paysAsAmazonAssociate =>
      [textUrl, ?isbnUrl].any(_amazonTag.hasMatch);

  Uri linkFor(Book book) {
    final isbn = book.isbn?.replaceAll(RegExp(r'[\s-]'), '') ?? '';
    final template = switch (isbnUrl) {
      final isbnUrl? when isbn.isNotEmpty => isbnUrl,
      _ => textUrl,
    };
    final values = {
      'isbn': isbn,
      'title': book.title,
      'author': book.authors.firstOrNull ?? '',
    };
    final link = template
        .replaceAllMapped(
          _slot,
          (slot) => Uri.encodeComponent(values[slot.group(1)]!),
        )
        .replaceAll(_danglingSpace, '');
    return Uri.parse(
      affiliateUrl?.replaceAll('{url}', Uri.encodeComponent(link)) ?? link,
    );
  }

  @override
  List<Object?> get props => [id, name, region, textUrl, isbnUrl, affiliateUrl];
}

final List<BookStore> defaultBookStores = [
  for (final json in _defaultConfig) BookStore.fromJson(json),
];

const _defaultConfig = <Map<String, Object?>>[
  {
    'id': 'naiin',
    'name': 'Naiin',
    'region': 'thailand',
    'isbnUrl': 'https://www.naiin.com/search-result?title={isbn}',
    'textUrl': 'https://www.naiin.com/search-result?title={title}%20{author}',
  },
  {
    'id': 'se-ed',
    'name': 'SE-ED',
    'region': 'thailand',
    'isbnUrl': 'https://m.se-ed.com/Search/Result/keyword?key={isbn}',
    'textUrl':
        'https://m.se-ed.com/Search/Result/keyword?key={title}%20{author}',
  },
  {
    'id': 'kinokuniya-th',
    'name': 'Kinokuniya Thailand',
    'region': 'thailand',
    'isbnUrl': 'https://thailand.kinokuniya.com/products?keywords={isbn}',
    'textUrl':
        'https://thailand.kinokuniya.com/products?keywords={title}%20{author}',
  },
  {
    'id': 'shopee-th',
    'name': 'Shopee',
    'region': 'thailand',
    'textUrl': 'https://shopee.co.th/search?keyword={title}%20{author}',
  },
  {
    'id': 'amazon',
    'name': 'Amazon',
    'region': 'global',
    'isbnUrl': 'https://www.amazon.com/s?k={isbn}&i=stripbooks',
    'textUrl': 'https://www.amazon.com/s?k={title}%20{author}&i=stripbooks',
  },
  {
    'id': 'bookshop-org',
    'name': 'Bookshop.org',
    'region': 'global',
    'isbnUrl': 'https://bookshop.org/search?keywords={isbn}',
    'textUrl': 'https://bookshop.org/search?keywords={title}%20{author}',
  },
];
