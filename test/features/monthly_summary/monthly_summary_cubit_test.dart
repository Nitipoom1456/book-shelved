import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/monthly_summary/monthly_stats.dart';
import 'package:book_shelved/features/monthly_summary/monthly_summary_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'monthly_stats_test.dart' show book;

void main() {
  late MockBookRepository books;
  final november = DateTime(2026, 11);
  DateTime now() => DateTime(2026, 12, 22);
  final library = [book(added: DateTime(2026, 11, 12))];

  setUp(() => books = MockBookRepository());

  blocTest<MonthlySummaryCubit, MonthlySummaryState>(
    'loads the month from the library',
    setUp: () =>
        when(() => books.booksWithStatus(MonthlyReminders.libraryStatuses))
            .thenAnswer((_) async => library),
    build: () => MonthlySummaryCubit(books, month: november, now: now),
    act: (cubit) => cubit.load(),
    expect: () => [
      MonthlySummaryState(
        status: MonthlySummaryStatus.ready,
        stats: MonthlyStats.of(november, library, now),
      ),
    ],
  );

  blocTest<MonthlySummaryCubit, MonthlySummaryState>(
    'fails when the library cannot be read',
    setUp: () =>
        when(() => books.booksWithStatus(MonthlyReminders.libraryStatuses))
            .thenThrow(StateError('disk')),
    build: () => MonthlySummaryCubit(books, month: november, now: now),
    act: (cubit) => cubit.load(),
    expect: () => [
      const MonthlySummaryState(status: MonthlySummaryStatus.failure),
    ],
  );

  blocTest<MonthlySummaryCubit, MonthlySummaryState>(
    'fails without a month',
    build: () => MonthlySummaryCubit(books, month: null, now: now),
    act: (cubit) => cubit.load(),
    expect: () => [
      const MonthlySummaryState(status: MonthlySummaryStatus.failure),
    ],
    verify: (_) => verifyZeroInteractions(books),
  );

  test('starts out loading', () {
    final cubit = MonthlySummaryCubit(books, month: november, now: now);
    addTearDown(cubit.close);

    expect(cubit.state.status, MonthlySummaryStatus.loading);
  });
}
