import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/catalog/measure_book.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_dependencies.dart';

void main() {
  const dimensions = BookDimensions(heightMm: 240);
  late MockBookCatalog catalog;
  late MockBookRepository books;

  Book book({String? volume = 'vol', BookDimensions known = .none}) => Book(
    id: 'b',
    title: 'Dune',
    authors: const [],
    status: BookStatus.dong,
    pileId: 'main',
    addedAt: DateTime(2026),
    googleBooksId: volume,
    dimensions: known,
  );

  setUp(() {
    catalog = MockBookCatalog();
    books = MockBookRepository();
    when(() => catalog.volume('vol')).thenAnswer(
      (_) async => const CatalogBook(
        googleBooksId: 'vol',
        title: 'Dune',
        dimensions: dimensions,
      ),
    );
    when(() => books.setDimensions('b', dimensions))
        .thenAnswer((_) async => book(known: dimensions));
  });

  test('saves what the volume says', () async {
    await catalog.measure(book(), books);

    verify(() => books.setDimensions('b', dimensions)).called(1);
  });

  test('asks nothing for a manual book or one already measured', () async {
    await catalog.measure(book(volume: null), books);
    await catalog.measure(book(known: dimensions), books);

    verifyNever(() => catalog.volume(any()));
  });

  test('saves nothing when the catalog fails or knows no size', () async {
    when(() => catalog.volume('vol'))
        .thenThrow(const CatalogException('offline'));
    await catalog.measure(book(), books);
    when(() => catalog.volume('vol')).thenAnswer(
      (_) async => const CatalogBook(googleBooksId: 'vol', title: 'Dune'),
    );
    await catalog.measure(book(), books);

    verifyNever(() => books.setDimensions('b', dimensions));
  });
}
