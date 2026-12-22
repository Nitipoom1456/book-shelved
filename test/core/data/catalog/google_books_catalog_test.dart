import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/catalog/google_books_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _volume({
  String id = 'vol1',
  String? title = 'Dune',
  List<String>? authors = const ['Frank Herbert'],
  int? pageCount = 535,
  Map<String, String>? imageLinks,
  List<Map<String, String>>? identifiers,
  Object? dimensions,
}) => {
  'id': id,
  'volumeInfo': {
    'title': ?title,
    'authors': ?authors,
    'pageCount': ?pageCount,
    'imageLinks': ?imageLinks,
    'industryIdentifiers': ?identifiers,
    'dimensions': ?dimensions,
  },
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  late List<Uri> requests;

  GoogleBooksCatalog catalogReturning(
    http.Response Function(http.Request request) respond, {
    String? apiKey,
    Duration timeout = const Duration(seconds: 10),
  }) {
    requests = [];
    return GoogleBooksCatalog(
      MockClient((request) async {
        requests.add(request.url);
        return respond(request);
      }),
      apiKey: apiKey,
      timeout: timeout,
    );
  }

  group('dimensions', () {
    Future<BookDimensions> read(Object? dimensions) async {
      final catalog = catalogReturning(
        (_) => _json(_volume(dimensions: dimensions)),
      );
      return (await catalog.volume('vol1'))!.dimensions;
    }

    test('are read in millimeters', () async {
      expect(
        await read({
          'height': '24.00 cm',
          'width': '165 mm',
          'thickness': '1.00 in',
        }),
        const BookDimensions(heightMm: 240, widthMm: 165, thicknessMm: 25.4),
      );
    });

    test('keep the fields that make sense and drop the others', () async {
      expect(
        await read({
          'height': '21.00 cm',
          'width': '0.00 cm',
          'thickness': 'thick',
        }),
        const BookDimensions(heightMm: 210),
      );
    });

    test('are empty when the volume has none', () async {
      expect(await read(null), BookDimensions.none);
      expect(await read('24 cm'), BookDimensions.none);
    });
  });

  group('search', () {
    test('queries the Google Books volumes endpoint', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      await catalog.search('dune');

      final url = requests.single;
      expect(url.scheme, 'https');
      expect(url.host, 'www.googleapis.com');
      expect(url.path, '/books/v1/volumes');
      expect(url.queryParameters['q'], 'dune');
    });

    test('sends a Thai query unchanged', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      await catalog.search('ความสุขของกะทิ');

      expect(requests.single.queryParameters['q'], 'ความสุขของกะทิ');
    });

    test('keeps the case of the query', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      await catalog.search('Dune MESSIAH');

      expect(requests.single.queryParameters['q'], 'Dune MESSIAH');
    });

    test('sends no key when none is given', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      await catalog.search('dune');

      expect(requests.single.queryParameters.containsKey('key'), isFalse);
    });

    test('sends the API key when one is given', () async {
      final catalog = catalogReturning(
        (_) => _json({'totalItems': 0}),
        apiKey: 'secret',
      );

      await catalog.search('dune');

      expect(requests.single.queryParameters['key'], 'secret');
    });

    test('ignores an empty API key', () async {
      final catalog = catalogReturning(
        (_) => _json({'totalItems': 0}),
        apiKey: '',
      );

      await catalog.search('dune');

      expect(requests.single.queryParameters.containsKey('key'), isFalse);
    });

    test('returns no books when nothing matches', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      expect(await catalog.search('zzzz'), isEmpty);
    });

    test('maps every volume to a catalog book', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [
            _volume(
              imageLinks: {
                'thumbnail': 'http://books.google.com/t.jpg?id=vol1&zoom=1',
              },
              identifiers: [
                {'type': 'ISBN_10', 'identifier': '0441172717'},
                {'type': 'ISBN_13', 'identifier': '9780441172719'},
              ],
            ),
            _volume(id: 'vol2', title: 'Dune Messiah', pageCount: null),
          ],
        }),
      );

      final books = await catalog.search('dune');

      expect(books, [
        const CatalogBook(
          googleBooksId: 'vol1',
          title: 'Dune',
          authors: ['Frank Herbert'],
          pageCount: 535,
          coverUrl: 'https://books.google.com/t.jpg?id=vol1&zoom=1',
          isbn: '9780441172719',
        ),
        const CatalogBook(
          googleBooksId: 'vol2',
          title: 'Dune Messiah',
          authors: ['Frank Herbert'],
        ),
      ]);
    });

    test('decodes a Thai title from UTF-8', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [
            _volume(title: 'ข้างหลังภาพ', authors: ['ศรีบูรพา']),
          ],
        }),
      );

      final book = (await catalog.search('ข้างหลังภาพ')).single;

      expect(book.title, 'ข้างหลังภาพ');
      expect(book.authors, ['ศรีบูรพา']);
    });

    test('picks the largest cover and upgrades it to https', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [
            _volume(
              imageLinks: {
                'smallThumbnail': 'http://books.google.com/s.jpg',
                'thumbnail': 'http://books.google.com/t.jpg',
                'medium': 'http://books.google.com/m.jpg',
                'large': 'http://books.google.com/l.jpg',
              },
            ),
          ],
        }),
      );

      final book = (await catalog.search('dune')).single;

      expect(book.coverUrl, 'https://books.google.com/l.jpg');
    });

    test('removes the page curl from cover images', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [
            _volume(
              imageLinks: {
                'thumbnail':
                    'http://books.google.com/t.jpg?id=a&zoom=1&edge=curl',
              },
            ),
          ],
        }),
      );

      final book = (await catalog.search('dune')).single;

      expect(book.coverUrl, 'https://books.google.com/t.jpg?id=a&zoom=1');
    });

    test('uses the ISBN-10 when there is no ISBN-13', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [
            _volume(
              identifiers: [
                {'type': 'ISBN_10', 'identifier': '0441172717'},
              ],
            ),
          ],
        }),
      );

      final book = (await catalog.search('dune')).single;

      expect(book.isbn, '0441172717');
    });

    test('skips volumes without a title', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [_volume(title: null), _volume(id: 'vol2')],
        }),
      );

      final books = await catalog.search('dune');

      expect(books.map((b) => b.googleBooksId), ['vol2']);
    });

    test('throws CatalogException when the API fails', () async {
      final catalog = catalogReturning(
        (_) => _json({'error': <String, Object?>{}}, 429),
      );

      await expectLater(
        catalog.search('dune'),
        throwsA(isA<CatalogException>()),
      );
    });

    test('throws CatalogException when the response is not JSON', () async {
      final catalog = catalogReturning((_) => http.Response('<html>', 200));

      await expectLater(
        catalog.search('dune'),
        throwsA(isA<CatalogException>()),
      );
    });

    test('throws CatalogException when the network fails', () async {
      final catalog = GoogleBooksCatalog(
        MockClient((_) => throw http.ClientException('offline')),
      );

      await expectLater(
        catalog.search('dune'),
        throwsA(isA<CatalogException>()),
      );
    });

    test('throws CatalogException when the TLS handshake fails', () async {
      final catalog = GoogleBooksCatalog(
        MockClient((_) => throw const HandshakeException('captive portal')),
      );

      await expectLater(
        catalog.search('dune'),
        throwsA(isA<CatalogException>()),
      );
    });

    test('throws CatalogException when the connection drops', () async {
      final catalog = GoogleBooksCatalog(
        MockClient((_) => throw const SocketException('connection reset')),
      );

      await expectLater(
        catalog.search('dune'),
        throwsA(isA<CatalogException>()),
      );
    });

    test('throws CatalogException when the API does not answer', () async {
      final never = Completer<http.Response>();
      final catalog = GoogleBooksCatalog(
        MockClient((_) => never.future),
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        catalog.search('dune'),
        throwsA(isA<CatalogException>()),
      );
    });
  });

  group('lookupIsbn', () {
    test('searches by ISBN without hyphens or spaces', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [_volume()],
        }),
      );

      final books = await catalog.lookupIsbn('978-0-441 17271-9');

      expect(requests.single.queryParameters['q'], 'isbn:9780441172719');
      expect(books.single.title, 'Dune');
    });
  });

  group('browse', () {
    test('asks for an author, in a language when given', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      await catalog.browse(
        const BrowseQuery.author('Frank Herbert', language: 'th'),
      );

      final query = requests.single.queryParameters;
      expect(query['q'], 'inauthor:"Frank Herbert"');
      expect(query['langRestrict'], 'th');
      expect(query['printType'], 'books');
    });

    test('asks for a word on a subject shelf', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      await catalog.browse(
        const BrowseQuery.subject('History', word: 'ไทย', language: 'th'),
      );
      await catalog.browse(
        const BrowseQuery.subject('Fantasy', word: 'มังกร', shelf: 'Fiction'),
      );

      expect(requests.map((url) => url.queryParameters['q']), [
        'ไทย subject:"History"',
        'มังกร subject:"Fiction"',
      ]);
    });

    test('asks for the next page of a subject', () async {
      final catalog = catalogReturning((_) => _json({'totalItems': 0}));

      await catalog.browse(const BrowseQuery.subject('History', page: 1));

      final query = requests.single.queryParameters;
      expect(query['q'], 'subject:"History"');
      expect(query['startIndex'], '20');
      expect(query.containsKey('langRestrict'), isFalse);
    });

    test('reads what a card shows', () async {
      final catalog = catalogReturning(
        (_) => _json({
          'items': [
            {
              'id': 'vol1',
              'volumeInfo': {
                'title': 'Dune',
                'authors': ['Frank Herbert'],
                'categories': [
                  'Fiction / Science Fiction / General',
                  'Fiction / Classics',
                ],
                'description': '<p>Sand &amp; <b>spice</b>.</p>',
                'publishedDate': '1965-08-01',
                'language': 'en',
              },
            },
          ],
        }),
      );

      final book = (await catalog.browse(const BrowseQuery.subject('Fiction')))
          .single;

      expect(book.categories, ['Fiction']);
      expect(book.description, 'Sand & spice.');
      expect(book.publishedYear, 1965);
      expect(book.language, 'en');
    });
  });

  test('volume reads one book by its id', () async {
    final catalog = catalogReturning((_) => _json(_volume()));

    final book = await catalog.volume('vol1');

    expect(requests.single.path, '/books/v1/volumes/vol1');
    expect(book?.title, 'Dune');
  });
}
