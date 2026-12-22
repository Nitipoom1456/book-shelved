import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:http/http.dart' as http;

class GoogleBooksCatalog implements BookCatalog {
  new(this._client, {this.apiKey, this.timeout = const Duration(seconds: 10)});

  final http.Client _client;
  final String? apiKey;
  final Duration timeout;

  static const _pageSize = 20;
  static final _length = RegExp(r'^(\d+(?:\.\d+)?)\s*(mm|cm|in)$');
  static final _breaks = RegExp('<br ?/?>|</p>', caseSensitive: false);
  static final _tags = RegExp('<[^>]+>');
  static final _blankLines = RegExp(r'\s*\n\s*\n\s*');
  static const _entities = {
    '&nbsp;': ' ',
    '&quot;': '"',
    '&#39;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&amp;': '&',
  };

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

  @override
  Future<List<CatalogBook>> browse(BrowseQuery query) => _volumes(
    switch (query) {
      BrowseQuery(:final author?) => 'inauthor:"$author"',
      BrowseQuery(:final word?, :final subject, :final shelf) =>
        '$word subject:"${shelf ?? subject}"',
      BrowseQuery(:final subject) => 'subject:"$subject"',
    },
    options: {
      'printType': 'books',
      'langRestrict': ?query.language,
      if (query.page > 0) 'startIndex': '${query.page * _pageSize}',
    },
  );

  @override
  Future<CatalogBook?> volume(String googleBooksId) async {
    final body = await _get('/books/v1/volumes/$googleBooksId');
    return body is Map<String, Object?> ? _toBook(body) : null;
  }

  Future<List<CatalogBook>> _volumes(
    String query, {
    Map<String, String> options = const {},
  }) async {
    final body = await _get('/books/v1/volumes', {
      'q': query,
      'maxResults': '$_pageSize',
      ...options,
    });
    final items = body is Map<String, Object?> ? body['items'] : null;
    if (items is! List<Object?>) return const [];
    return items
        .whereType<Map<String, Object?>>()
        .map(_toBook)
        .nonNulls
        .toList();
  }

  Future<Object?> _get(
    String path, [
    Map<String, String> parameters = const {},
  ]) async {
    final key = apiKey;
    final url = Uri.https('www.googleapis.com', path, {
      ...parameters,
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
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const CatalogException('Google Books sent an unreadable answer');
    }
  }

  CatalogBook? _toBook(Map<String, Object?> volume) {
    final id = volume['id'];
    final info = volume['volumeInfo'];
    if (id is! String || info is! Map<String, Object?>) return null;
    final title = info['title'];
    if (title is! String || title.trim().isEmpty) return null;
    final pageCount = info['pageCount'];
    return CatalogBook(
      googleBooksId: id,
      title: title,
      subtitle: info['subtitle'] as String?,
      authors: _strings(info['authors']),
      pageCount: pageCount is int && pageCount > 0 ? pageCount : null,
      coverUrl: _coverUrl(info['imageLinks']),
      isbn: _isbn(info['industryIdentifiers']),
      categories: {
        for (final category in _strings(info['categories']))
          category.split(' / ').first,
      }.toList(),
      description: _plain(info['description']),
      publishedYear: _year(info['publishedDate']),
      language: info['language'] as String?,
      dimensions: _dimensions(info['dimensions']),
    );
  }

  static BookDimensions _dimensions(Object? json) {
    if (json is! Map<String, Object?>) return BookDimensions.none;
    return BookDimensions(
      heightMm: _millimeters(json['height'], min: 80, max: 450),
      widthMm: _millimeters(json['width'], min: 50, max: 450),
      thicknessMm: _millimeters(
        json['thickness'],
        min: 1,
        max: BookSize.thickestMm,
      ),
    );
  }

  static double? _millimeters(
    Object? length, {
    required double min,
    required double max,
  }) {
    final parts = length is String ? _length.firstMatch(length.trim()) : null;
    if (parts == null) return null;
    final unit = switch (parts[2]) {
      'cm' => 10.0,
      'in' => 25.4,
      _ => 1.0,
    };
    final value = double.parse(parts[1]!) * unit;
    return value >= min && value <= max ? value : null;
  }

  static List<String> _strings(Object? json) =>
      json is List<Object?> ? json.whereType<String>().toList() : const [];

  static int? _year(Object? date) => date is String && date.length >= 4
      ? int.tryParse(date.substring(0, 4))
      : null;

  static String? _plain(Object? html) {
    if (html is! String) return null;
    var text = html.replaceAll(_breaks, '\n').replaceAll(_tags, '');
    for (final MapEntry(key: entity, value: sign) in _entities.entries) {
      text = text.replaceAll(entity, sign);
    }
    text = text.replaceAll(_blankLines, '\n\n').trim();
    return text.isEmpty ? null : text;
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
