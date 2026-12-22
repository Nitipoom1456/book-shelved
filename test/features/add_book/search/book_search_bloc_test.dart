import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/features/add_book/search/book_search_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockCatalog extends Mock implements BookCatalog;

const _dune = CatalogBook(googleBooksId: 'dune', title: 'Dune');
const _piranesi = CatalogBook(googleBooksId: 'piranesi', title: 'Piranesi');
const _afterDebounce = Duration(milliseconds: 400);

void main() {
  late _MockCatalog catalog;

  setUp(() {
    catalog = _MockCatalog();
    when(() => catalog.search(any())).thenAnswer((_) async => [_dune]);
    when(() => catalog.lookupIsbn(any())).thenAnswer((_) async => [_dune]);
  });

  BookSearchBloc build() => BookSearchBloc(catalog);

  test('starts idle', () {
    expect(build().state, const BookSearchIdle());
  });

  test('waits for typing to pause before searching', () async {
    final bloc = build()..add(const QueryChanged('dune'));

    await Future<void>.delayed(const Duration(milliseconds: 150));
    verifyNever(() => catalog.search(any()));

    await Future<void>.delayed(const Duration(milliseconds: 300));
    verify(() => catalog.search('dune')).called(1);
    await bloc.close();
  });

  blocTest<BookSearchBloc, BookSearchState>(
    'searches only the last query typed within the debounce window',
    build: build,
    act: (bloc) => bloc
      ..add(const QueryChanged('d'))
      ..add(const QueryChanged('du'))
      ..add(const QueryChanged('dune')),
    wait: _afterDebounce,
    expect: () => const [
      BookSearchLoading('dune'),
      BookSearchResults('dune', [_dune]),
    ],
    verify: (_) {
      verify(() => catalog.search('dune')).called(1);
      verifyNever(() => catalog.search('d'));
      verifyNever(() => catalog.search('du'));
    },
  );

  final slowDune = Completer<List<CatalogBook>>();

  blocTest<BookSearchBloc, BookSearchState>(
    'drops a slow search when a newer query arrives',
    setUp: () {
      when(() => catalog.search('dune')).thenAnswer((_) => slowDune.future);
      when(() => catalog.search('piranesi'))
          .thenAnswer((_) async => [_piranesi]);
    },
    build: build,
    act: (bloc) async {
      bloc.add(const QueryChanged('dune'));
      await Future<void>.delayed(_afterDebounce);
      bloc.add(const QueryChanged('piranesi'));
      await Future<void>.delayed(_afterDebounce);
      slowDune.complete([_dune]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    },
    expect: () => const [
      BookSearchLoading('dune'),
      BookSearchLoading('piranesi'),
      BookSearchResults('piranesi', [_piranesi]),
    ],
  );

  const thaiOne = CatalogBook(title: 'หนึ่ง', language: 'th');
  const thaiTwo = CatalogBook(title: 'สอง', language: 'th');
  const english = CatalogBook(title: 'One', language: 'en');
  const found = [_dune, thaiOne, english, thaiTwo];

  for (final (thaiFirst, ordered) in [
    (true, [thaiOne, thaiTwo, _dune, english]),
    (false, found),
  ]) {
    blocTest<BookSearchBloc, BookSearchState>(
      thaiFirst
          ? 'puts Thai results first and keeps the order otherwise'
          : 'keeps the order of Google Books',
      setUp: () =>
          when(() => catalog.search(any())).thenAnswer((_) async => found),
      build: () => BookSearchBloc(catalog, thaiFirst: thaiFirst),
      act: (bloc) => bloc.add(const QueryChanged('one')),
      wait: _afterDebounce,
      expect: () => [
        const BookSearchLoading('one'),
        BookSearchResults('one', ordered),
      ],
    );
  }

  blocTest<BookSearchBloc, BookSearchState>(
    'reports when nothing matches',
    setUp: () => when(() => catalog.search(any())).thenAnswer((_) async => []),
    build: build,
    act: (bloc) => bloc.add(const QueryChanged('zzzz')),
    wait: _afterDebounce,
    expect: () => const [BookSearchLoading('zzzz'), BookSearchEmpty('zzzz')],
  );

  blocTest<BookSearchBloc, BookSearchState>(
    'reports an error when the catalog fails',
    setUp: () =>
        when(() => catalog.search(any()))
            .thenThrow(const CatalogException('offline')),
    build: build,
    act: (bloc) => bloc.add(const QueryChanged('dune')),
    wait: _afterDebounce,
    expect: () => const [BookSearchLoading('dune'), BookSearchError('dune')],
  );

  blocTest<BookSearchBloc, BookSearchState>(
    'reports an error instead of loading forever on an unexpected failure',
    setUp: () => when(() => catalog.search(any())).thenThrow(Exception('boom')),
    build: build,
    act: (bloc) => bloc.add(const QueryChanged('dune')),
    wait: _afterDebounce,
    expect: () => const [BookSearchLoading('dune'), BookSearchError('dune')],
  );

  blocTest<BookSearchBloc, BookSearchState>(
    'goes back to idle for a blank query without searching',
    build: build,
    seed: () => const BookSearchResults('dune', [_dune]),
    act: (bloc) => bloc.add(const QueryChanged('   ')),
    wait: _afterDebounce,
    expect: () => const [BookSearchIdle()],
    verify: (_) => verifyNever(() => catalog.search(any())),
  );

  blocTest<BookSearchBloc, BookSearchState>(
    'trims spaces around the query',
    build: build,
    act: (bloc) => bloc.add(const QueryChanged('  dune ')),
    wait: _afterDebounce,
    verify: (_) => verify(() => catalog.search('dune')).called(1),
  );

  blocTest<BookSearchBloc, BookSearchState>(
    'sends a Thai query unchanged',
    build: build,
    act: (bloc) => bloc.add(const QueryChanged('ความสุขของกะทิ')),
    wait: _afterDebounce,
    verify: (_) => verify(() => catalog.search('ความสุขของกะทิ')).called(1),
  );

  for (final isbn in ['9780441172719', '978-0-441-17271-9', '044117271X']) {
    blocTest<BookSearchBloc, BookSearchState>(
      'looks up $isbn as an ISBN',
      build: build,
      act: (bloc) => bloc.add(QueryChanged(isbn)),
      wait: _afterDebounce,
      expect: () => [
        BookSearchLoading(isbn),
        BookSearchResults(isbn, const [_dune]),
      ],
      verify: (_) {
        verify(() => catalog.lookupIsbn(isbn)).called(1);
        verifyNever(() => catalog.search(any()));
      },
    );
  }

  blocTest<BookSearchBloc, BookSearchState>(
    'searches a number that is not an ISBN as text',
    build: build,
    act: (bloc) => bloc.add(const QueryChanged('1984')),
    wait: _afterDebounce,
    verify: (_) {
      verify(() => catalog.search('1984')).called(1);
      verifyNever(() => catalog.lookupIsbn(any()));
    },
  );
}
