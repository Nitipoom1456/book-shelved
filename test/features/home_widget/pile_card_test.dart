import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/themes/readable_background.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/home_widget/pile_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Book _book(
  String id, {
  required DateTime added,
  String pileId = Pile.defaultId,
  int? color,
}) => Book(
  id: id,
  title: 'Book $id',
  authors: const [],
  status: BookStatus.dong,
  pileId: pileId,
  addedAt: added,
  pageCount: 300,
  spineColor: color,
);

void main() {
  final english = lookupAppLocalizations(const Locale('en'));
  final thai = lookupAppLocalizations(const Locale('th'));
  final old = _book('old', added: DateTime(2025, 11, 6, 9), pileId: 'other');
  final young = _book('young', added: DateTime(2026, 12, 20));

  Map<String, Object?> card({
    AppLocalizations? l10n,
    bool unlocked = true,
    List<Book>? unread,
    List<Book>? pile,
  }) => PileCard.of(
    l10n: l10n ?? english,
    unlocked: unlocked,
    unread: unread ?? [young, old],
    pile: pile ?? [young],
  );

  test('the small widget gets the longest wait in any pile', () {
    expect(
      card()['book'],
      allOf(
        containsPair('title', 'Book old'),
        containsPair('since', '2025-11-06'),
        containsPair('link', 'gongbook://widget/book/old?homeWidget'),
      ),
    );
  });

  test('the medium widget gets the count and height of its pile', () {
    final pile = card(pile: [young, young])['pile']! as Map<String, Object?>;

    expect(pile['books'], '2 books waiting');
    expect(pile['height'], endsWith('cm tall'));
  });

  test('day texts are templates the widget fills in', () {
    expect(card(), containsPair('dayZero', 'New to the pile'));
    expect(card(), containsPair('dayOne', '1 day in the pile'));
    expect(card(), containsPair('dayOther', '# days in the pile'));
    expect(card(l10n: thai), containsPair('dayOther', 'ดอง # วัน'));
    expect(card(l10n: thai), containsPair('dayOne', 'ดอง 1 วัน'));
  });

  test('a free phone sends the offer and no books', () {
    final locked = card(unlocked: false);

    expect(locked['unlocked'], isFalse);
    expect(locked['locked'], 'Unlock with Lifetime');
    expect(locked['lockedLink'], 'gongbook://widget/paywall?homeWidget');
    expect(locked, isNot(contains('book')));
    expect(locked, isNot(contains('pile')));
  });

  test('nothing unread leaves both out', () {
    final empty = card(unread: [], pile: []);

    expect(empty, isNot(contains('book')));
    expect(empty, isNot(contains('pile')));
    expect(empty['empty'], 'Zero books waiting. Impressive.');
  });

  test('the ink reads on every cover color', () {
    for (var red = 0; red < 256; red += 51) {
      for (var green = 0; green < 256; green += 51) {
        for (var blue = 0; blue < 256; blue += 51) {
          final color = Color.fromARGB(255, red, green, blue);
          final (:cover, :ink) = PileCard.readable(color);
          expect(
            contrastBetween(cover, ink),
            greaterThanOrEqualTo(4.5),
            reason: '$color',
          );
        }
      }
    }
  });

  test('a cover that already reads keeps its color', () {
    const navy = Color(0xFF3F4A6B);
    const mint = Color(0xFF7FB39A);

    expect(PileCard.readable(navy).cover, navy);
    expect(PileCard.readable(mint).cover, mint);
  });
}
