import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/notifications/reminder_planner.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/wrapped/wrapped_reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'wrapped_stats_test.dart' show wrappedBook;

void main() {
  late MockBookRepository books;
  final en = lookupAppLocalizations(const Locale('en'));
  final november = DateTime(2026, 11, 20, 12);
  final firstOfDecember = DateTime(2026, 12, 1, 10);

  setUpAll(() => registerFallbackValue(<BookStatus>{}));

  void library(List<Book> list) =>
      when(() => books.booksWithStatus(MonthlyReminders.libraryStatuses))
          .thenAnswer((_) async => list);

  setUp(() {
    books = MockBookRepository();
    library([
      wrappedBook(added: DateTime(2026, 3, 2)),
      wrappedBook(added: DateTime(2026, 5, 9)),
      wrappedBook(
        added: DateTime(2025, 1, 4),
        status: BookStatus.finished,
        started: DateTime(2026, 6),
        finished: DateTime(2026, 6, 20),
      ),
    ]);
  });

  Future<List<Reminder>> candidates({
    DateTime? from,
    DateTime? until,
    bool forced = false,
  }) {
    final start = from ?? november;
    return WrappedReminders(books, now: () => start, forced: forced).candidates(
      from: start,
      until: until ?? start.add(ReminderPlanner.window),
      l10n: en,
    );
  }

  test('fires on 1 December at 10:00 and opens the year', () async {
    expect(await candidates(), [
      Reminder(
        id: 'wrapped:2026',
        kind: ReminderKind.wrapped,
        due: firstOfDecember,
        title: 'Your Wrapped 2026 is ready',
        body: '1 finished, 2 added. Tap to play your year.',
        route: '/wrapped/2026',
      ),
    ]);
  });

  test('not for a year with nothing added or finished', () async {
    library([wrappedBook(added: DateTime(2025, 3, 2))]);

    expect(await candidates(), isEmpty);
  });

  test('wishes alone are not enough', () async {
    library([
      wrappedBook(added: DateTime(2026, 3, 2), status: BookStatus.wish),
    ]);

    expect(await candidates(), isEmpty);
  });

  test('not after 1 December has passed', () async {
    expect(await candidates(from: DateTime(2026, 12, 1, 11)), isEmpty);
  });

  test('not before the window reaches 1 December', () async {
    expect(await candidates(from: DateTime(2026, 9)), isEmpty);
  });

  test('is planned once a year, never twice', () async {
    final reminders = await candidates();
    expect(
      ReminderPlanner.plan(
        candidates: reminders,
        now: november,
        history: const [],
      ).single.id,
      'wrapped:2026',
    );

    final later = DateTime(2026, 12, 3, 12);
    expect(
      ReminderPlanner.plan(
        candidates: await candidates(from: firstOfDecember, until: later),
        now: later,
        history: [Delivery(id: 'wrapped:2026', at: firstOfDecember)],
      ),
      isEmpty,
    );
  });

  test('wins over an anniversary on the same day', () async {
    final anniversary = Reminder(
      id: 'anniversary:b:100',
      kind: ReminderKind.anniversary,
      due: DateTime(2026, 12, 1, 9),
      title: '100 days',
      body: 'A book has waited 100 days.',
      route: '/book/b',
    );

    final plan = ReminderPlanner.plan(
      candidates: [anniversary, ...await candidates()],
      now: november,
      history: const [],
    );

    expect([for (final r in plan) r.id], ['wrapped:2026']);
  });

  test('follows the Wrapped is ready switch', () {
    expect(WrappedReminders(books).kind, ReminderKind.wrapped);
  });

  test('FORCE_WRAPPED fires a minute from now in any month', () async {
    final july = DateTime(2026, 7, 14, 15);

    final reminders = await candidates(from: july, forced: true);

    expect(reminders.single.due, july.add(WrappedReminders.forcedDelay));
    expect(reminders.single.route, '/wrapped/2026');
  });
}
