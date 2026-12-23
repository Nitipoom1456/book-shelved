import 'dart:ui';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:flutter_test/flutter_test.dart';

Book _book({
  String title = 'Project Hail Mary',
  List<String> authors = const ['Andy Weir'],
  String? isbn,
}) => Book(
  id: 'b',
  title: title,
  authors: authors,
  status: BookStatus.wish,
  pileId: 'wishlist',
  addedAt: DateTime.utc(2026),
  isbn: isbn,
);

const _store = BookStore(
  id: 'shop',
  name: 'Shop',
  region: StoreRegion.global,
  isbnUrl: 'https://shop.example/s?k={isbn}&i=books',
  textUrl: 'https://shop.example/s?k={title}%20{author}&i=books',
);

void main() {
  group('linkFor', () {
    test('searches by ISBN when the book has one', () {
      expect(
        _store.linkFor(_book(isbn: '978-0-593-13520-4')).toString(),
        'https://shop.example/s?k=9780593135204&i=books',
      );
    });

    test('searches by title and first author without an ISBN', () {
      final link = _store.linkFor(
        _book(authors: ['Andy Weir', 'Someone Else']),
      );

      expect(
        link.toString(),
        'https://shop.example/s?k=Project%20Hail%20Mary%20Andy%20Weir&i=books',
      );
      expect(link.queryParameters['k'], 'Project Hail Mary Andy Weir');
    });

    test('falls back to the title when the store has no ISBN search', () {
      const store = BookStore(
        id: 'market',
        name: 'Market',
        region: StoreRegion.thailand,
        textUrl: 'https://market.example/search?keyword={title}%20{author}',
      );

      expect(store.linkFor(_book(isbn: '9780593135204')).queryParameters, {
        'keyword': 'Project Hail Mary Andy Weir',
      });
    });

    test('encodes a Thai title as UTF-8', () {
      final link = _store.linkFor(
        _book(title: 'สี่แผ่นดิน', authors: ['คึกฤทธิ์ ปราโมช']),
      );

      expect(
        link.toString(),
        'https://shop.example/s?k='
        '%E0%B8%AA%E0%B8%B5%E0%B9%88%E0%B9%81%E0%B8%9C%E0%B9%88%E0%B8%99'
        '%E0%B8%94%E0%B8%B4%E0%B8%99%20'
        '%E0%B8%84%E0%B8%B6%E0%B8%81%E0%B8%A4%E0%B8%97%E0%B8%98%E0%B8%B4'
        '%E0%B9%8C%20%E0%B8%9B%E0%B8%A3%E0%B8%B2%E0%B9%82%E0%B8%A1%E0%B8%8A'
        '&i=books',
      );
      expect(link.queryParameters['k'], 'สี่แผ่นดิน คึกฤทธิ์ ปราโมช');
    });

    test('keeps & # ? + and braces inside the title', () {
      final link = _store.linkFor(
        _book(title: 'Q&A #1? 1+1 {author}', authors: []),
      );

      expect(link.queryParameters, {'k': 'Q&A #1? 1+1 {author}', 'i': 'books'});
    });

    test('drops the trailing space when there is no author', () {
      expect(
        _store.linkFor(_book(authors: [])).toString(),
        'https://shop.example/s?k=Project%20Hail%20Mary&i=books',
      );
      expect(
        defaultBookStores
            .firstWhere((store) => store.id == 'shopee-th')
            .linkFor(_book(authors: []))
            .toString(),
        'https://shopee.co.th/search?keyword=Project%20Hail%20Mary',
      );
    });
  });

  group('affiliate links', () {
    const wrapped = BookStore(
      id: 'shop',
      name: 'Shop',
      region: StoreRegion.global,
      isbnUrl: 'https://shop.example/s?k={isbn}&i=books',
      textUrl: 'https://shop.example/s?k={title}%20{author}',
      affiliateUrl: 'https://go.example/r?to={url}&id=me-1',
    );

    test('keep an id that is part of the store link', () {
      const store = BookStore(
        id: 'shop',
        name: 'Shop',
        region: StoreRegion.global,
        isbnUrl: 'https://shop.example/a/me-1/{isbn}',
        textUrl: 'https://shop.example/s?k={title}%20{author}&tag=me-1',
      );

      expect(
        store.linkFor(_book(isbn: '9780593135204')).toString(),
        'https://shop.example/a/me-1/9780593135204',
      );
      expect(store.linkFor(_book(authors: [])).queryParameters, {
        'k': 'Project Hail Mary',
        'tag': 'me-1',
      });
    });

    test('carry the whole store link through a redirect', () {
      expect(
        wrapped.linkFor(_book(isbn: '9780593135204')).toString(),
        'https://go.example/r?to=https%3A%2F%2Fshop.example%2Fs%3Fk%3D'
        '9780593135204%26i%3Dbooks&id=me-1',
      );
    });

    for (final (title, authors, search) in [
      ('สี่แผ่นดิน', ['คึกฤทธิ์ ปราโมช'], 'สี่แผ่นดิน คึกฤทธิ์ ปราโมช'),
      ('Q&A #1? {url}', ['A+B'], 'Q&A #1? {url} A+B'),
      ('No author', <String>[], 'No author'),
    ]) {
      test('redirect to the right search for "$title"', () {
        final link = wrapped.linkFor(_book(title: title, authors: authors));

        expect(link.host, 'go.example');
        expect(link.queryParameters['id'], 'me-1');
        expect(link.queryParameters.keys, {'to', 'id'});
        final store = Uri.parse(link.queryParameters['to']!);
        expect(store.host, 'shop.example');
        expect(store.queryParameters, {'k': search});
      });
    }

    test('pay as an Amazon Associate only with a tag', () {
      BookStore amazon(String textUrl, {String? isbnUrl}) => BookStore(
        id: 'amazon',
        name: 'Amazon',
        region: StoreRegion.global,
        textUrl: textUrl,
        isbnUrl: isbnUrl,
      );
      const plain = 'https://www.amazon.com/s?k={title}&i=stripbooks';

      expect(amazon('$plain&tag=me-20').paysAsAmazonAssociate, isTrue);
      expect(
        amazon(
          plain,
          isbnUrl: 'https://www.amazon.com/s?tag=me-20&k={isbn}',
        ).paysAsAmazonAssociate,
        isTrue,
      );
      expect(amazon(plain).paysAsAmazonAssociate, isFalse);
      expect(
        amazon('https://shop.example/s?k={title}&tag=me').paysAsAmazonAssociate,
        isFalse,
      );
      expect(
        defaultBookStores.any((store) => store.paysAsAmazonAssociate),
        isFalse,
      );
    });
  });

  test('reads a store from server-shaped JSON', () {
    expect(
      BookStore.fromJson(const {
        'id': 'shop',
        'name': 'Shop',
        'region': 'global',
        'isbnUrl': 'https://shop.example/s?k={isbn}&i=books',
        'textUrl': 'https://shop.example/s?k={title}%20{author}&i=books',
        'affiliateUrl': null,
      }),
      _store,
    );
  });

  test('ships Thai and global stores with valid https links', () {
    expect(defaultBookStores.map((store) => store.name), [
      'Naiin',
      'SE-ED',
      'Kinokuniya Thailand',
      'Shopee',
      'Amazon',
      'Bookshop.org',
    ]);
    for (final store in defaultBookStores) {
      for (final book in [_book(), _book(isbn: '9780593135204')]) {
        final link = store.linkFor(book);
        expect(link.scheme, 'https', reason: store.id);
        expect(link.toString(), isNot(contains('{')), reason: store.id);
      }
    }
  });

  group('regionOf', () {
    test('is Thailand for a Thai language or a Thai country', () {
      expect(Bookstores.regionOf(const [Locale('th')]), StoreRegion.thailand);
      expect(
        Bookstores.regionOf(const [Locale('en', 'TH')]),
        StoreRegion.thailand,
      );
      expect(
        Bookstores.regionOf(const [Locale('en', 'US'), Locale('th', 'TH')]),
        StoreRegion.thailand,
      );
    });

    test('is global otherwise', () {
      expect(
        Bookstores.regionOf(const [Locale('en', 'US')]),
        StoreRegion.global,
      );
      expect(Bookstores.regionOf(const []), StoreRegion.global);
    });
  });
}
