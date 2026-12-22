import 'dart:convert';

import 'package:book_shelved/core/data/catalog/borrow_cover.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/catalog/google_books_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _cover = 'https://books.example/cover.jpg';

Map<String, Object?> _edition(
  String title, {
  String? subtitle,
  String? language = 'th',
  String? cover = _cover,
}) => {
  'id': 'other',
  'volumeInfo': {
    'title': title,
    'subtitle': ?subtitle,
    'language': ?language,
    'authors': ['Somebody Else'],
    if (cover != null) 'imageLinks': {'thumbnail': cover},
  },
};

void main() {
  late List<Uri> requests;

  setUp(() => requests = []);

  Future<String?> borrow(
    String title,
    List<Map<String, Object?>> editions, {
    String? subtitle,
    String? language = 'th',
    String? coverUrl,
    int status = 200,
  }) =>
      GoogleBooksCatalog(
        MockClient((request) async {
          requests.add(request.url);
          return http.Response(
            jsonEncode({'items': editions}),
            status,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      ).borrowCover(
        CatalogBook(
          googleBooksId: 'scanned',
          title: title,
          subtitle: subtitle,
          language: language,
          coverUrl: coverUrl,
        ),
      );

  test('takes the cover of a Thai edition with the same title', () async {
    final cover = await borrow('ช็อปปิงลิสต์ของฆาตกร', [
      _edition('ช็อปปิงลิสต์ของฆาตกร', cover: null),
      _edition(' ช็อปปิงลิสต์ของฆาตกร! '),
    ]);

    expect(cover, _cover);
    expect(requests.single.queryParameters['q'], 'ช็อปปิงลิสต์ของฆาตกร');
  });

  test('never uses another title', () async {
    expect(
      await borrow('บ้านเล็ก', [
        _edition('บ้านเล็กในป่าใหญ่'),
        _edition('บ้านเล็ก', subtitle: 'ภาคปลาย'),
      ]),
      isNull,
    );
  });

  test('never uses an edition in another language', () async {
    expect(
      await borrow('Dune', [
        _edition('Dune', language: 'en'),
        _edition('Dune', language: null),
      ]),
      isNull,
    );
  });

  for (final (mine, theirs) in [
    ('กุนซือหญิง เล่ม 1', 'กุนซือหญิง เล่ม 2'),
    ('กุนซือหญิง เล่ม 1', 'กุนซือหญิง เล่ม 11'),
    ('กุนซือหญิง เล่ม 1', 'กุนซือหญิง เล่ม 1-2'),
    ('กุนซือหญิง เล่ม 1', 'กุนซือหญิง'),
    ('กุนซือหญิง', 'กุนซือหญิง เล่ม 1'),
    ('กุนซือหญิง', 'กุนซือหญิง เล่ม 5 (เล่มจบ)'),
    ('กุนซือหญิง 1', 'กุนซือหญิง 2'),
    ('โคนัน 1 เล่ม 1', 'โคนัน เล่ม 11'),
    ('Oranges Vol. 1', 'Oranges Vol. 2'),
  ]) {
    test('"$mine" never gets the cover of "$theirs"', () async {
      expect(await borrow(mine, [_edition(theirs)]), isNull);
    });
  }

  for (final (mine, theirs) in [
    ('กุนซือหญิง เล่ม 2', 'กุนซือหญิง เล่ม ๒'),
    ('กุนซือหญิง เล่ม 2', 'กุนซือหญิง เล่มที่ 2'),
    ('กุนซือหญิง เล่ม 2', 'กุนซือหญิง เล่ม2 (เล่มจบ)'),
    ('กุนซือหญิง เล่ม 2', 'กุนซือหญิง 02'),
    ('Oranges Vol. 2', 'Oranges volume 2'),
    ('จิตวิทยา 101', 'จิตวิทยา 101'),
  ]) {
    test('"$mine" and "$theirs" are the same volume', () async {
      expect(await borrow(mine, [_edition(theirs)]), _cover);
    });
  }

  test('reads a volume number that sits in the subtitle', () async {
    final second = [_edition('สี่แผ่นดิน', subtitle: 'เล่ม 2')];

    expect(await borrow('สี่แผ่นดิน', second), isNull);
    expect(await borrow('สี่แผ่นดิน', second, subtitle: 'เล่ม 1'), isNull);
    expect(await borrow('สี่แผ่นดิน', second, subtitle: 'เล่ม 2'), _cover);
    expect(await borrow('สี่แผ่นดิน เล่ม 2', second), _cover);
  });

  test('asks nothing for a book with a cover or not in Thai', () async {
    final editions = [_edition('Dune')];

    expect(await borrow('Dune', editions, coverUrl: 'own.jpg'), isNull);
    expect(await borrow('Dune', editions, language: 'en'), isNull);
    expect(requests, isEmpty);
  });

  test('a failed search borrows nothing', () async {
    expect(await borrow('บ้าน', [_edition('บ้าน')], status: 503), isNull);
    expect(requests, hasLength(1));
  });
}
