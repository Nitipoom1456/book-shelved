import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/monthly_summary/monthly_copy.dart';
import 'package:book_shelved/features/monthly_summary/monthly_stats.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

var _ids = 0;

Book book({
  required DateTime added,
  BookStatus status = BookStatus.dong,
  DateTime? bought,
  DateTime? started,
  DateTime? finished,
  int pages = 500,
}) => Book(
  id: '${_ids++}',
  title: 'Book',
  authors: const [],
  status: status,
  pileId: 'main',
  addedAt: added,
  purchasedAt: bought,
  startedAt: started,
  finishedAt: finished,
  pageCount: pages,
);

void main() {
  final november = DateTime(2026, 11);
  final thick = PileHeight.bookCentimeters(500);
  DateTime later() => DateTime(2026, 12, 22);

  MonthlyStats stats(List<Book> books, {DateTime Function()? clock}) =>
      MonthlyStats.of(november, books, clock ?? later);

  group('MonthlyStats', () {
    test('counts the books added that month', () {
      final result = stats([
        book(added: DateTime(2026, 10, 31, 23, 59)),
        book(added: DateTime(2026, 11)),
        book(added: DateTime(2026, 11, 30, 23, 59)),
        book(added: DateTime(2026, 12)),
      ]);

      expect(result.added, 2);
    });

    test('a bought wish joins the pile when it was bought', () {
      final result = stats([
        book(added: DateTime(2026, 9, 3), bought: DateTime(2026, 11, 8)),
        book(added: DateTime(2026, 11, 3), bought: DateTime(2020, 1, 8)),
      ]);

      expect(result.added, 2);
    });

    test('counts finished books, not given-up ones', () {
      final result = stats([
        book(
          added: DateTime(2026, 1, 2),
          status: BookStatus.finished,
          started: DateTime(2026, 10, 2),
          finished: DateTime(2026, 11, 4),
        ),
        book(
          added: DateTime(2026, 1, 2),
          status: BookStatus.dnf,
          started: DateTime(2026, 10, 2),
          finished: DateTime(2026, 11, 5),
        ),
        book(
          added: DateTime(2026, 1, 2),
          status: BookStatus.finished,
          started: DateTime(2026, 9, 2),
          finished: DateTime(2026, 10, 30),
        ),
      ]);

      expect(result.finished, 1);
    });

    test('pile height before and after the month', () {
      final result = stats([
        book(added: DateTime(2026, 3, 2)),
        book(
          added: DateTime(2026, 3, 2),
          status: BookStatus.reading,
          started: DateTime(2026, 11, 10),
        ),
        book(
          added: DateTime(2026, 3, 2),
          status: BookStatus.finished,
          started: DateTime(2026, 11, 2),
          finished: DateTime(2026, 11, 20),
        ),
        book(added: DateTime(2026, 11, 12), pages: 100),
        book(
          added: DateTime(2026, 3, 2),
          status: BookStatus.reading,
          started: DateTime(2026, 10, 3),
        ),
      ]);

      expect(result.heightBefore, closeTo(thick * 3, 1e-9));
      expect(
        result.heightAfter,
        closeTo(thick + PileHeight.bookCentimeters(100), 1e-9),
      );
      expect(result.shorterCentimeters, 6);
    });

    test('leaves wishes out', () {
      final result = stats([
        book(added: DateTime(2026, 11, 2), status: BookStatus.wish),
      ]);

      expect(result.added, 0);
      expect(result.heightAfter, 0);
    });

    test('an empty month is not active', () {
      final result = stats([book(added: DateTime(2026, 3, 2))]);

      expect(result.active, isFalse);
      expect(result.heightBefore, result.heightAfter);
    });

    test('a month still running stops at the clock', () {
      final result = stats([
        book(added: DateTime(2026, 11, 3)),
        book(added: DateTime(2026, 11, 20)),
      ], clock: () => DateTime(2026, 11, 15));

      expect(result.added, 1);
      expect(result.heightAfter, closeTo(thick, 1e-9));
    });

    test('starts the month at local midnight on the 1st', () {
      final result = MonthlyStats.of(
        DateTime(2026, 11, 17, 15),
        const [],
        () => DateTime(2027),
      );

      expect(result.month, DateTime(2026, 11));
    });
  });

  group('copy', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final th = lookupAppLocalizations(const Locale('th'));

    MonthlyStats month({
      int added = 0,
      int finished = 0,
      double before = 40,
      double after = 40,
    }) => MonthlyStats(
      month: november,
      added: added,
      finished: finished,
      heightBefore: before,
      heightAfter: after,
    );

    test('title names the month', () {
      expect(en.monthlyTitleOf(month()), 'Your pile in November');
      expect(th.monthlyTitleOf(month()), 'กองดองเดือนพฤศจิกายน');
    });

    test('a pile that got shorter', () {
      final shrank = month(finished: 2, before: 42, after: 39);

      expect(
        en.monthlyBodyOf(shrank),
        '2 books finished, 3 cm shorter. The pile noticed.',
      );
      expect(
        th.monthlyBodyOf(shrank),
        'อ่านจบ 2 เล่ม กองเตี้ยลง 3 ซม. กองเริ่มรู้ตัวแล้ว',
      );
    });

    test('a pile that grew', () {
      final grew = month(added: 4, finished: 1, before: 40, after: 44);

      expect(
        en.monthlyBodyOf(grew),
        '4 new books joined, 1 finished. Good taste, busy month.',
      );
      expect(
        th.monthlyBodyOf(grew),
        'มาใหม่ 4 เล่ม อ่านจบ 1 เล่ม รสนิยมดี เดือนนี้งานยุ่ง',
      );
    });

    test('leaves out a zero instead of saying it', () {
      expect(
        en.monthlyBodyOf(month(added: 1, before: 40, after: 42)),
        '1 new book joined. Good taste, busy month.',
      );
      expect(
        en.monthlyBodyOf(month(added: 1, before: 44, after: 40)),
        '4 cm shorter. The pile noticed.',
      );
      expect(
        en.monthlyBodyOf(month(finished: 1)),
        '1 book finished. The pile noticed.',
      );
    });

    test('a change that rounds to 0 cm counts as grew', () {
      expect(
        en.monthlyBodyOf(month(added: 1, finished: 1, before: 40.3, after: 40)),
        '1 new book joined, 1 finished. Good taste, busy month.',
      );
    });
  });

  test('a book on the shelf between two reads is not in the pile', () {
    final again = Book(
      id: 'again',
      title: 'Again',
      authors: const [],
      status: BookStatus.dong,
      pileId: 'main',
      addedAt: DateTime(2026),
      pageCount: 500,
      pastReads: [
        BookRead(
          startedAt: DateTime(2026, 2),
          finishedAt: DateTime(2026, 11, 3),
          returnedAt: DateTime(2026, 11, 20),
        ),
      ],
    );

    expect(MonthlyStats.inPileAt(again, DateTime(2026, 1, 15)), isTrue);
    expect(MonthlyStats.inPileAt(again, DateTime(2026, 11, 10)), isFalse);
    expect(MonthlyStats.inPileAt(again, DateTime(2026, 12)), isTrue);
    expect(stats([again]).finished, 1);
    expect(stats([again]).added, 0);
  });
}
