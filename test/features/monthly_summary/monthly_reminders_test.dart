import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'monthly_stats_test.dart' show book;

void main() {
  late MockBookRepository books;
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() => registerFallbackValue(<BookStatus>{}));

  setUp(() {
    books = MockBookRepository();
    when(() => books.booksWithStatus(MonthlyReminders.libraryStatuses))
        .thenAnswer((_) async => []);
  });

  void library(List<Book> list) =>
      when(() => books.booksWithStatus(MonthlyReminders.libraryStatuses))
          .thenAnswer((_) async => list);

  Future<List<Reminder>> candidates({
    required DateTime from,
    required DateTime until,
    DateTime? now,
    int? usualHour,
  }) => MonthlyReminders(
    books,
    usualHour: () => usualHour,
    now: () => now ?? from,
  ).candidates(from: from, until: until, l10n: en);

  test('on the 1st at 09:00, about the month before', () async {
    library([
      book(added: DateTime(2026, 3, 2)),
      book(
        added: DateTime(2026, 3, 2),
        status: BookStatus.finished,
        started: DateTime(2026, 11, 2),
        finished: DateTime(2026, 11, 20),
      ),
    ]);

    final reminders = await candidates(
      from: DateTime(2026, 11, 22, 12),
      until: DateTime(2026, 12, 22, 12),
      now: DateTime(2026, 12, 22),
    );

    expect(reminders, [
      Reminder(
        id: 'monthly:2026-11',
        kind: ReminderKind.monthly,
        due: DateTime(2026, 12, 1, 9),
        title: 'Your pile in November',
        body: '1 book finished, 4 cm shorter. The pile noticed.',
        route: '/month/2026-11',
      ),
    ]);
  });

  test('a quiet month sends nothing', () async {
    library([book(added: DateTime(2026, 3, 2))]);

    final reminders = await candidates(
      from: DateTime(2026, 11, 22, 12),
      until: DateTime(2026, 12, 22, 12),
    );

    expect(reminders, isEmpty);
  });

  test('every 1st in the window', () async {
    library([
      book(added: DateTime(2027, 1, 10)),
      book(added: DateTime(2027, 2, 10)),
    ]);

    final reminders = await candidates(
      from: DateTime(2027, 1, 31, 12),
      until: DateTime(2027, 3, 2, 12),
      now: DateTime(2027, 3, 2),
    );

    expect(reminders.map((r) => r.id), ['monthly:2027-01', 'monthly:2027-02']);
    expect(reminders.map((r) => r.due), [
      DateTime(2027, 2, 1, 9),
      DateTime(2027, 3, 1, 9),
    ]);
  });

  test('skips a 1st before the window opens', () async {
    library([book(added: DateTime(2026, 11, 10))]);

    final reminders = await candidates(
      from: DateTime(2026, 12, 1, 9),
      until: DateTime(2026, 12, 31, 9),
    );

    expect(reminders, isEmpty);
  });

  test('does not read the library when no 1st is in the window', () async {
    final reminders = await candidates(
      from: DateTime(2026, 12, 2),
      until: DateTime(2026, 12, 31),
    );

    expect(reminders, isEmpty);
    verifyNever(() => books.booksWithStatus(any()));
  });

  group('delivery hour', () {
    setUp(() => library([book(added: DateTime(2026, 11, 10))]));

    test('the usual open hour when it is after 09:00', () async {
      final reminders = await candidates(
        from: DateTime(2026, 11, 22, 12),
        until: DateTime(2026, 12, 22, 12),
        usualHour: 20,
      );

      expect(reminders.single.due, DateTime(2026, 12, 1, 20));
    });

    test('09:00 when the usual hour is earlier or at night', () async {
      for (final hour in [7, 8, 22, 23]) {
        final reminders = await candidates(
          from: DateTime(2026, 11, 22, 12),
          until: DateTime(2026, 12, 22, 12),
          usualHour: hour,
        );

        expect(reminders.single.due, DateTime(2026, 12, 1, 9), reason: '$hour');
      }
    });
  });

  group('month keys', () {
    test('round-trip', () {
      expect(MonthlyReminders.key(DateTime(2026, 3)), '2026-03');
      expect(MonthlyReminders.parse('2026-03'), DateTime(2026, 3));
    });

    test('reject anything else', () {
      for (final key in ['2026-13', '2026-00', '2026-3', 'november', '']) {
        expect(MonthlyReminders.parse(key), isNull, reason: key);
      }
    });
  });
}
