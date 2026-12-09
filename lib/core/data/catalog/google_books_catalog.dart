import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:http/http.dart' as http;

class GoogleBooksCatalog implements BookCatalog {
  new(this._client, {this.apiKey, this.timeout = const Duration(seconds: 10)});

  final http.Client _client;
  final String? apiKey;
  final Duration timeout;

  static const _coverSizes = [
    'extraLarge',
    'large',
    'medium',
    'small',
    'thumbnail',
    'smallThumbnail',
  ];

  @override
  Future<List<CatalogBook>> search(String query) => _volumes(query);

  @override
  Future<List<CatalogBook>> lookupIsbn(String isbn) =>
      _volumes('isbn:${isbn.replaceAll(RegExp(r'[\s-]'), '')}');

  Future<List<CatalogBook>> _volumes(String query) async {
    final key = apiKey;
    final url = Uri.https('www.googleapis.com', '/books/v1/volumes', {
      'q': query,
      'maxResults': '20',
      if (key != null && key.isNotEmpty) 'key': key,
    });
    final http.Response response;
    try {
      response = await _client.get(url).timeout(timeout);
    } on TimeoutException {
      throw const CatalogException('Google Books did not answer in time');
    } on http.ClientException catch (e) {
      throw CatalogException(e.message);
    } on IOException catch (e) {
      throw CatalogException(e.toString());
    }
    if (response.statusCode != 200) {
      throw CatalogException('Google Books answered ${response.statusCode}');
    }
    final Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const CatalogException('Google Books sent an unreadable answer');
    }
    final items = body is Map<String, Object?> ? body['items'] : null;
    if (items is! List<Object?>) return const [];
    return items
        .whereType<Map<String, Object?>>()
        .map(_toBook)
        .nonNulls
        .toList();
  }

  CatalogBook? _toBook(Map<String, Object?> volume) {
    final id = volume['id'];
    final info = volume['volumeInfo'];
    if (id is! String || info is! Map<String, Object?>) return null;
    final title = info['title'];
    if (title is! String || title.trim().isEmpty) return null;
    final authors = info['authors'];
    final pageCount = info['pageCount'];
    return CatalogBook(
      googleBooksId: id,
      title: title,
      authors: authors is List<Object?>
          ? authors.whereType<String>().toList()
          : const [],
      pageCount: pageCount is int && pageCount > 0 ? pageCount : null,
      coverUrl: _coverUrl(info['imageLinks']),
      isbn: _isbn(info['industryIdentifiers']),
    );
  }

  String? _coverUrl(Object? imageLinks) {
    if (imageLinks is! Map<String, Object?>) return null;
    for (final size in _coverSizes) {
      final link = imageLinks[size];
      if (link is String && link.isNotEmpty) {
        final uri = Uri.parse(link);
        final query = Map.of(uri.queryParameters)..remove('edge');
        return uri
            .replace(
              scheme: 'https',
              queryParameters: query.isEmpty ? null : query,
            )
            .toString();
      }
    }
    return null;
  }

  String? _isbn(Object? identifiers) {
    if (identifiers is! List<Object?>) return null;
    final byType = {
      for (final entry in identifiers.whereType<Map<String, Object?>>())
        entry['type']: entry['identifier'],
    };
    final isbn = byType['ISBN_13'] ?? byType['ISBN_10'];
    return isbn is String ? isbn : null;
  }
}
