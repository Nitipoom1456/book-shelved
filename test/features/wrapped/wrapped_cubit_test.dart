import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/wrapped/wrapped_cubit.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'wrapped_stats_test.dart' show wrappedBook;

void main() {
  late MockBookRepository books;
  DateTime december() => DateTime(2026, 12, 22);
  DateTime november() => DateTime(2026, 11, 22);
  final library = [
    wrappedBook(added: DateTime(2024, 5)),
    wrappedBook(added: DateTime(2026, 2)),
  ];

  setUpAll(() => registerFallbackValue(<BookStatus>{}));

  setUp(() {
    books = MockBookRepository();
    when(() => books.booksWithStatus(MonthlyReminders.libraryStatuses))
        .thenAnswer((_) async => library);
  });

  group('WrappedCubit', () {
    blocTest<WrappedCubit, WrappedState>(
      'loads the year from the library',
      build: () => WrappedCubit(books, year: 2026, now: december),
      act: (cubit) => cubit.load(),
      expect: () => [
        WrappedState(
          status: WrappedStatus.ready,
          stats: WrappedStats.of(2026, library, december),
        ),
      ],
    );

    blocTest<WrappedCubit, WrappedState>(
      'says so when the library cannot be read',
      setUp: () =>
          when(() => books.booksWithStatus(any()))
              .thenThrow(StateError('disk')),
      build: () => WrappedCubit(books, year: 2026, now: december),
      act: (cubit) => cubit.load(),
      expect: () => [const WrappedState(status: WrappedStatus.failure)],
    );
  });

  group('WrappedArchiveCubit', () {
    blocTest<WrappedArchiveCubit, WrappedArchiveState>(
      'lists this year in December, with the past years',
      build: () => WrappedArchiveCubit(
        books,
        openYear: WrappedSeason(now: december).openYear,
        now: december,
      ),
      act: (cubit) => cubit.load(),
      expect: () => [
        const WrappedArchiveState(
          status: WrappedStatus.ready,
          openYear: 2026,
          years: [
            WrappedYear(year: 2026, finished: 0, added: 1),
            WrappedYear(year: 2024, finished: 0, added: 1),
          ],
        ),
      ],
    );

    blocTest<WrappedArchiveCubit, WrappedArchiveState>(
      'keeps this year out before December',
      build: () => WrappedArchiveCubit(
        books,
        openYear: WrappedSeason(now: november).openYear,
        now: november,
      ),
      act: (cubit) => cubit.load(),
      expect: () => [
        const WrappedArchiveState(
          status: WrappedStatus.ready,
          years: [WrappedYear(year: 2024, finished: 0, added: 1)],
        ),
      ],
    );

    blocTest<WrappedArchiveCubit, WrappedArchiveState>(
      'says so when the library cannot be read',
      setUp: () =>
          when(() => books.booksWithStatus(any()))
              .thenThrow(StateError('disk')),
      build: () => WrappedArchiveCubit(books, openYear: null, now: november),
      act: (cubit) => cubit.load(),
      expect: () => [const WrappedArchiveState(status: WrappedStatus.failure)],
    );
  });

  group('WrappedSeason', () {
    test('opens in December only', () {
      expect(WrappedSeason(now: december, forced: false).openYear, 2026);
      expect(WrappedSeason(now: november, forced: false).openYear, isNull);
    });

    test('the flag opens it in any month', () {
      expect(WrappedSeason(now: november, forced: true).openYear, 2026);
    });
  });
}
