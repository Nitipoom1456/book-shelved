import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/anniversary_reminders.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase database;
  late DriftBookRepository books;
  final en = lookupAppLocalizations(const Locale('en'));
  final th = lookupAppLocalizations(const Locale('th'));

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    books = DriftBookRepository(database, now: () => DateTime(2026, 12, 22));
  });

  tearDown(() => database.close());

  Future<Book> bought(String title, DateTime on) =>
      books.addBook(NewBook(title: title, purchasedAt: on));

  Future<List<Reminder>> candidates({
    required DateTime from,
    required DateTime until,
    int? usualHour,
    AppLocalizations? l10n,
  }) => AnniversaryReminders(
    books,
    usualHour: () => usualHour,
  ).candidates(from: from, until: until, l10n: l10n ?? en);

  group('milestones', () {
    test('100 days after the purchase, at 19:00', () async {
      final book = await bought('Sapiens', DateTime(2026, 9, 20));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders, [
        Reminder(
          id: 'anniversary:${book.id}:100d',
          kind: ReminderKind.anniversary,
          due: DateTime(2026, 12, 29, 19),
          title: '100 days of ดอง',
          body: '“Sapiens” has waited 100 days. No rush, it’s a patient book.',
          route: '/book/${book.id}',
        ),
      ]);
    });

    test(
      'counts from the day it was added when there is no purchase date',
      () async {
        final book = await books.addBook(const NewBook(title: 'Dune'));

        final reminders = await candidates(
          from: DateTime(2027, 3, 2),
          until: DateTime(2027, 4, 30),
        );

        expect(reminders.single.id, 'anniversary:${book.id}:100d');
        expect(reminders.single.due, DateTime(2027, 4, 1, 19));
      },
    );

    test('one year, naming the month it joined the pile', () async {
      final book = await bought('Sapiens', DateTime(2025, 12, 30));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders.single.id, 'anniversary:${book.id}:1y');
      expect(reminders.single.due, DateTime(2026, 12, 30, 19));
      expect(reminders.single.title, 'A whole year in the pile');
      expect(
        reminders.single.body,
        '“Sapiens” has been pickling since last December. '
        'Fully fermented. Tonight, maybe?',
      );
    });

    test('every later year', () async {
      final book = await bought('Sapiens', DateTime(2023, 1, 5));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders.single.id, 'anniversary:${book.id}:4y');
      expect(reminders.single.due, DateTime(2027, 1, 5, 19));
      expect(reminders.single.title, '4 years in the pile');
      expect(
        reminders.single.body,
        '“Sapiens” is officially vintage. Ready when you are.',
      );
      expect(reminders.single.route, '/book/${book.id}');
    });

    test(
      'a book bought on 29 February has its anniversary on the 28th',
      () async {
        await bought('Leap', DateTime(2024, 2, 29));

        final reminders = await candidates(
          from: DateTime(2027, 2, 2),
          until: DateTime(2027, 3, 3),
        );

        expect(reminders.single.due, DateTime(2027, 2, 28, 19));
      },
    );

    test('Thai copy', () async {
      await bought('สี่แผ่นดิน', DateTime(2025, 12, 30));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
        l10n: th,
      );

      expect(reminders.single.title, 'ดองครบ 1 ปีพอดี');
      expect(
        reminders.single.body,
        '“สี่แผ่นดิน” ดองมาตั้งแต่ธันวาปีที่แล้ว '
        'ได้ที่แล้ว คืนนี้ลองเปิดสักหน้าไหม',
      );
    });

    test('cuts a long title at 28 characters', () async {
      await bought(
        'The Hitchhiker’s Guide to the Galaxy',
        DateTime(2026, 9, 20),
      );

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(
        reminders.single.body,
        startsWith('“The Hitchhiker’s Guide to th…”'),
      );
    });
  });

  test('cuts a Thai title without splitting its marks', () async {
    await bought(
      'ข้างหลังภาพที่ไม่มีวันลืมเลือนของศรีบูรพา',
      DateTime(2026, 9, 20),
    );

    final reminders = await candidates(
      from: DateTime(2026, 12, 22, 12),
      until: DateTime(2027, 1, 21, 12),
    );

    expect(
      reminders.single.body,
      startsWith('“ข้างหลังภาพที่ไม่มีวันลืมเลือนของศรีบูร…”'),
    );
  });

  group('grouping', () {
    test('one notification for a busy day, opening the pile', () async {
      await bought('Newer', DateTime(2026, 9, 20));
      await bought('Oldest', DateTime(2024, 12, 29));
      await bought('Middle', DateTime(2025, 12, 29));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders, [
        Reminder(
          id: 'anniversary:2026-12-29',
          kind: ReminderKind.anniversary,
          due: DateTime(2026, 12, 29, 19),
          title: '3 books, one big day',
          body:
              '“Oldest” turns 2 years, and 2 more books hit a milestone today.',
          route: '/',
        ),
      ]);
    });

    test('names the earlier of two books bought the same day', () async {
      await bought('Evening', DateTime(2026, 9, 20, 20));
      await bought('Morning', DateTime(2026, 9, 20, 8));
      await bought('Next day', DateTime(2026, 9, 21));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders, hasLength(2));
      final group = reminders.firstWhere((r) => r.route == '/');
      expect(group.due, DateTime(2026, 12, 29, 19));
      expect(
        group.body,
        '“Morning” turns 100 days, and 1 more book hits a milestone today.',
      );
    });
  });

  group('skips', () {
    test('a book read before its anniversary', () async {
      final book = await bought('Sapiens', DateTime(2026, 9, 20));
      await books.changeStatus(book.id, BookStatus.reading);

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders, isEmpty);
    });

    test('wishes', () async {
      await books.addBook(
        NewBook(
          title: 'Wish',
          pileId: Pile.defaultWishId,
          purchasedAt: DateTime(2026, 9, 20),
        ),
      );

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders, isEmpty);
    });

    test('milestones already past for a back-dated book', () async {
      final book = await bought('Old', DateTime(2020, 3, 2));

      final none = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );
      final next = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 3, 31),
      );

      expect(none, isEmpty);
      expect(next.single.id, 'anniversary:${book.id}:7y');
    });

    test('a milestone after the window closes', () async {
      await bought('Fresh', DateTime(2026, 12, 2));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
      );

      expect(reminders, isEmpty);
    });

    test('a milestone due before the window opens', () async {
      await bought('Sapiens', DateTime(2026, 9, 20));

      final reminders = await candidates(
        from: DateTime(2026, 12, 29, 19),
        until: DateTime(2027, 1, 28, 19),
      );

      expect(reminders, isEmpty);
    });
  });

  group('delivery hour', () {
    test('the hour the app is usually opened', () async {
      await bought('Sapiens', DateTime(2026, 9, 20));

      final reminders = await candidates(
        from: DateTime(2026, 12, 22, 12),
        until: DateTime(2027, 1, 21, 12),
        usualHour: 8,
      );

      expect(reminders.single.due, DateTime(2026, 12, 29, 8));
    });

    test('19:00 when the usual hour is in quiet hours', () async {
      await bought('Sapiens', DateTime(2026, 9, 20));

      for (final hour in [22, 23, 0, 7]) {
        final reminders = await candidates(
          from: DateTime(2026, 12, 22, 12),
          until: DateTime(2027, 1, 21, 12),
          usualHour: hour,
        );

        expect(
          reminders.single.due,
          DateTime(2026, 12, 29, 19),
          reason: '$hour',
        );
      }
    });
  });
}
