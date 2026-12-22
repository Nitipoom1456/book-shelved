import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/features/shelf/shelf_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBookRepository extends Mock implements BookRepository;

Book _book(
  String id, {
  BookStatus status = BookStatus.finished,
  DateTime? finishedAt,
}) => Book(
  id: id,
  title: 'Book $id',
  authors: const [],
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime(2024, 3),
  finishedAt: finishedAt,
);

void main() {
  group('ShelfRow.group', () {
    test('makes no rows for an empty shelf', () {
      expect(ShelfRow.group(const []), isEmpty);
    });

    test('puts one row per year, newest year on top', () {
      final rows = ShelfRow.group([
        _book('a', finishedAt: DateTime(2024, 5)),
        _book('b', finishedAt: DateTime(2026, 1, 2)),
        _book('c', finishedAt: DateTime(2025, 7, 9)),
      ]);

      expect(rows.map((row) => row.year), [2026, 2025, 2024]);
    });

    test('keeps finish order inside a row and rests dnf books apart', () {
      final first = _book('a', finishedAt: DateTime(2026, 1, 2));
      final dropped = _book(
        'b',
        status: BookStatus.dnf,
        finishedAt: DateTime(2026, 2, 3),
      );
      final second = _book('c', finishedAt: DateTime(2026, 3, 4));

      final rows = ShelfRow.group([first, dropped, second]);

      expect(rows, [
        ShelfRow(year: 2026, finished: [first, second], resting: [dropped]),
      ]);
    });

    test('a year with only dnf books still gets a row', () {
      final dropped = _book(
        'a',
        status: BookStatus.dnf,
        finishedAt: DateTime(2025, 6),
      );

      expect(ShelfRow.group([dropped]), [
        ShelfRow(year: 2025, resting: [dropped]),
      ]);
    });

    test('reads the year in local time', () {
      final local = DateTime(2025, 12, 31, 23, 30);

      final rows = ShelfRow.group([_book('a', finishedAt: local.toUtc())]);

      expect(rows.single.year, 2025);
    });

    test('a book with no finish date counts in the year it was added', () {
      expect(ShelfRow.group([_book('a')]).single.year, 2024);
    });

    test('leaves out books that are not finished or dnf', () {
      expect(
        ShelfRow.group([
          _book('a', status: BookStatus.dong),
          _book('b', status: BookStatus.reading),
          _book('c', status: BookStatus.wish),
        ]),
        isEmpty,
      );
    });
  });

  group('ShelfState', () {
    test('counts finished and resting books and the first year', () {
      final state = ShelfState(
        rows: [
          ShelfRow(year: 2026, finished: [_book('a'), _book('b')]),
          ShelfRow(
            year: 2024,
            finished: [_book('c')],
            resting: [_book('d', status: BookStatus.dnf)],
          ),
        ],
        loaded: true,
      );

      expect(state.finishedCount, 3);
      expect(state.restingCount, 1);
      expect(state.firstYear, 2024);
      expect(state.empty, isFalse);
    });

    test('an empty shelf has no first year', () {
      expect(const ShelfState().firstYear, isNull);
      expect(const ShelfState().empty, isTrue);
    });
  });

  group('ShelfCubit', () {
    late _MockBookRepository books;
    late StreamController<List<Book>> shelf;

    setUp(() {
      books = _MockBookRepository();
      shelf = StreamController<List<Book>>();
      when(books.watchShelf).thenAnswer((_) => shelf.stream);
    });

    tearDown(() => shelf.close());

    final book = _book('a', finishedAt: DateTime(2026, 4));

    test('starts empty and not loaded', () {
      expect(ShelfCubit(books: books).state, const ShelfState());
    });

    blocTest<ShelfCubit, ShelfState>(
      'groups the shelf into rows as it changes',
      build: () => ShelfCubit(books: books),
      act: (_) {
        shelf
          ..add(const [])
          ..add([book]);
      },
      expect: () => [
        const ShelfState(loaded: true),
        ShelfState(
          rows: [
            ShelfRow(year: 2026, finished: [book]),
          ],
          loaded: true,
        ),
      ],
    );

    blocTest<ShelfCubit, ShelfState>(
      'keeps the last rows when the stream fails',
      build: () => ShelfCubit(books: books),
      act: (_) async {
        shelf.add([book]);
        await Future<void>.delayed(Duration.zero);
        shelf.addError(Exception('disk'));
      },
      skip: 1,
      expect: () => [
        ShelfState(
          rows: [
            ShelfRow(year: 2026, finished: [book]),
          ],
          loaded: true,
          failed: true,
        ),
      ],
    );
  });
}
