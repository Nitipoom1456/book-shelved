import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:flutter_test/flutter_test.dart';

Book _book(
  String id, {
  required DateTime addedAt,
  DateTime? purchasedAt,
  BookStatus status = BookStatus.dong,
  DateTime? startedAt,
  DateTime? finishedAt,
}) => Book(
  id: id,
  title: id,
  authors: const [],
  status: status,
  pileId: Pile.defaultId,
  addedAt: addedAt,
  purchasedAt: purchasedAt,
  startedAt: startedAt,
  finishedAt: finishedAt,
);

void main() {
  final added = DateTime.utc(2026, 12, 10, 9);

  group('dongSince', () {
    test('is the purchase date when there is one', () {
      final bought = DateTime.utc(2024, 3);
      expect(_book('a', addedAt: added, purchasedAt: bought).dongSince, bought);
    });

    test('falls back to when the book was added', () {
      expect(_book('a', addedAt: added).dongSince, added);
    });
  });

  group('byDongAgeNewestFirst', () {
    test('puts the longest-dong book last', () {
      final old = _book('old', addedAt: added, purchasedAt: DateTime.utc(2023));
      final fresh = _book('fresh', addedAt: DateTime.utc(2026, 12));
      final middle = _book(
        'middle',
        addedAt: added,
        purchasedAt: DateTime.utc(2025),
      );

      final pile = [old, fresh, middle]..sort(Book.byDongAgeNewestFirst);

      expect(pile.map((b) => b.id), ['fresh', 'middle', 'old']);
    });

    test('on the same purchase date the later-added book is higher', () {
      final bought = DateTime.utc(2025, 6);
      final first = _book('first', addedAt: added, purchasedAt: bought);
      final second = _book(
        'second',
        addedAt: added.add(const Duration(minutes: 1)),
        purchasedAt: bought,
      );

      final pile = [first, second]..sort(Book.byDongAgeNewestFirst);

      expect(pile.map((b) => b.id), ['second', 'first']);
    });

    test('is total, so equal dates still sort the same way every time', () {
      final a = _book('a', addedAt: added);
      final b = _book('b', addedAt: added);

      expect(Book.byDongAgeNewestFirst(a, b), lessThan(0));
      expect(Book.byDongAgeNewestFirst(b, a), greaterThan(0));
    });
  });

  group('daysInPile', () {
    final now = DateTime(2026, 12, 10, 8);

    test('counts calendar days since the book started waiting', () {
      final book = _book(
        'a',
        addedAt: DateTime(2026, 12, 10),
        purchasedAt: DateTime(2026, 5, 9, 23),
      );

      expect(book.daysInPile(now), 215);
    });

    test('is zero for a book bought today', () {
      final book = _book('a', addedAt: DateTime(2026, 12, 10, 7));

      expect(book.daysInPile(now), 0);
    });

    test('stops counting when reading started', () {
      final book = _book(
        'a',
        addedAt: DateTime(2026, 12),
        purchasedAt: DateTime(2026, 11),
        status: BookStatus.finished,
        startedAt: DateTime(2026, 11, 21, 18),
        finishedAt: DateTime(2026, 12, 5),
      );

      expect(book.daysInPile(now), 20);
    });

    test('never goes below zero for a purchase date in the future', () {
      final book = _book(
        'a',
        addedAt: DateTime(2026, 12, 10),
        purchasedAt: DateTime(2026, 12, 24),
      );

      expect(book.daysInPile(now), 0);
    });
  });
}
