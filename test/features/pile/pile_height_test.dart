import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:flutter_test/flutter_test.dart';

Book _book(
  String id,
  int? pageCount, [
  BookDimensions dimensions = BookDimensions.none,
]) => Book(
  id: id,
  title: id,
  authors: const [],
  status: BookStatus.dong,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026),
  pageCount: pageCount,
  dimensions: dimensions,
);

void main() {
  test('the pile is the sum of its books', () {
    final pile = [_book('a', 300), _book('b', 100), _book('c', null)];
    expect(PileHeight.centimeters(pile), closeTo(2.1 + 0.9 + 1.74, 1e-9));
  });

  test('the pile adds up the real thicknesses', () {
    final pile = [
      _book('a', 300, const BookDimensions(thicknessMm: 2)),
      _book('b', 300, const BookDimensions(thicknessMm: 53.5)),
      _book('c', 300),
    ];

    expect(PileHeight.centimeters(pile), closeTo(0.2 + 5.35 + 2.1, 1e-9));
  });

  test('an empty pile is 0 cm', () {
    expect(PileHeight.centimeters(const []), 0);
  });

  test('a hundred 300-page books stand about 2.1 m tall', () {
    final pile = [for (var i = 0; i < 100; i++) _book('$i', 300)];
    expect(PileHeight.centimeters(pile), closeTo(210, 1e-6));
  });

  test('shows centimeters below one meter and meters from there', () {
    expect(PileHeight.unitFor(0), HeightUnit.centimeters);
    expect(PileHeight.unitFor(99.4), HeightUnit.centimeters);
    expect(PileHeight.unitFor(99.5), HeightUnit.meters);
    expect(PileHeight.unitFor(140), HeightUnit.meters);
  });
}
