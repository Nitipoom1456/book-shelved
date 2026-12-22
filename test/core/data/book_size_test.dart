import 'package:book_shelved/core/data/book_size.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('measured dimensions win over the estimate', () {
    final size = BookSize.of(
      dimensions: const BookDimensions(
        heightMm: 240,
        widthMm: 165,
        thicknessMm: 30,
      ),
      pageCount: 100,
    );

    expect(size.heightMm, 240);
    expect(size.widthMm, 165);
    expect(size.thicknessMm, 30);
    expect(size.source, SizeSource.api);
    expect(size.sizeClass, SizeClass.b5);
  });

  test('a height alone borrows the width of the nearest class', () {
    final size = BookSize.of(
      dimensions: const BookDimensions(heightMm: 180),
      pageCount: 200,
    );

    expect(size.widthMm, SizeClass.pocket.widthMm);
    expect(size.thicknessMm, closeTo(15, 1e-9));
    expect(size.source, SizeSource.api);
  });

  test(
    'a chip overrides height and width but keeps the measured thickness',
    () {
      final size = BookSize.of(
        dimensions: const BookDimensions(
          heightMm: 240,
          widthMm: 165,
          thicknessMm: 30,
        ),
        chosen: SizeClass.pocket,
        pageCount: 100,
      );

      expect(size.heightMm, 180);
      expect(size.widthMm, 110);
      expect(size.thicknessMm, 30);
      expect(size.source, SizeSource.chip);
    },
  );

  test('a thickness alone is still an estimated size', () {
    final size = BookSize.of(
      dimensions: const BookDimensions(thicknessMm: 42),
      pageCount: 300,
    );

    expect(size.source, SizeSource.estimate);
    expect(size.thicknessMm, 42);
  });

  test('the page count guesses the class', () {
    expect(SizeClass.guess(null), SizeClass.a5);
    expect(SizeClass.guess(0), SizeClass.a5);
    expect(SizeClass.guess(160), SizeClass.pocket);
    expect(SizeClass.guess(161), SizeClass.a5);
    expect(SizeClass.guess(700), SizeClass.a5);
    expect(SizeClass.guess(1108), SizeClass.b5);
  });

  test('unknown page counts are assumed to be 240 pages', () {
    expect(BookSize.thicknessOf(null), BookSize.thicknessOf(240));
    expect(BookSize.thicknessOf(0), BookSize.thicknessOf(240));
  });
}
