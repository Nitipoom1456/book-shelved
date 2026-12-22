import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Book _book({
  String id = 'book-1',
  int? spineColor,
  BookDimensions dimensions = BookDimensions.none,
  SizeClass? sizeClass,
}) => Book(
  id: id,
  title: 'Dune',
  authors: const ['Frank Herbert'],
  status: BookStatus.dong,
  pileId: 'main',
  addedAt: DateTime.utc(2026),
  dimensions: dimensions,
  sizeClass: sizeClass,
  spineColor: spineColor,
);

void main() {
  group('StableSeed', () {
    test('gives the same hash for the same text every time', () {
      expect(StableSeed.hash('book-1'), StableSeed.hash('book-1'));
      expect(StableSeed.hash('book-1'), isNot(StableSeed.hash('book-2')));
    });

    test('is FNV-1a so it never changes between runs or platforms', () {
      expect(StableSeed.hash(''), 0x811c9dc5);
      expect(StableSeed.hash('a'), 0xe40c292c);
      expect(StableSeed.hash('foobar'), 0xbf9cf968);
    });

    test('hashes Thai text', () {
      expect(StableSeed.hash('กองดอง'), StableSeed.hash('กองดอง'));
      expect(StableSeed.hash('กองดอง'), isNot(StableSeed.hash('กองดอน')));
    });

    test('a salt gives an independent value for the same text', () {
      expect(
        StableSeed.hash('book-1', salt: 1),
        isNot(StableSeed.hash('book-1')),
      );
    });

    test('unit stays in 0 up to but not including 1', () {
      for (var i = 0; i < 500; i++) {
        expect(StableSeed.unit('book-$i'), inInclusiveRange(0, 1));
        expect(StableSeed.unit('book-$i'), lessThan(1));
      }
    });
  });

  group('one scale', () {
    const pixelsPerMm = SpineMetrics.baseLength / SpineMetrics.longestMm;

    test('length and thickness use the same pixels per millimeter', () {
      final book = _book(
        dimensions: const BookDimensions(heightMm: 200, thicknessMm: 40),
      );

      expect(
        SpineMetrics.size(book),
        within<Size>(
          distance: 1e-9,
          from: const Size(200 * pixelsPerMm, 40 * pixelsPerMm),
        ),
      );
    });

    test('a pocket book is shorter than a B5 one', () {
      final pocket = _book(sizeClass: SizeClass.pocket);
      final b5 = _book(sizeClass: SizeClass.b5);

      expect(SpineMetrics.length(pocket), closeTo(180 * pixelsPerMm, 1e-9));
      expect(SpineMetrics.length(b5), closeTo(250 * pixelsPerMm, 1e-9));
    });

    test('a very thin book stays visible but still counts its real height', () {
      final leaflet = _book(dimensions: const BookDimensions(thicknessMm: 2));

      expect(SpineMetrics.thickness(leaflet), SpineMetrics.minThickness);
      expect(leaflet.size.thicknessMm, 2);
    });

    test('nothing is drawn longer than the longest book', () {
      final atlas = _book(dimensions: const BookDimensions(heightMm: 420));

      expect(SpineMetrics.length(atlas), SpineMetrics.baseLength);
    });

    test('only an estimated length varies between books', () {
      final guessed = {
        for (var i = 0; i < 100; i++) SpineMetrics.length(_book(id: 'b$i')),
      };
      final chosen = {
        for (var i = 0; i < 100; i++)
          SpineMetrics.length(_book(id: 'b$i', sizeClass: SizeClass.a5)),
      };

      expect(guessed.length, greaterThan(80));
      expect(
        guessed,
        everyElement(
          closeTo(
            210 * pixelsPerMm,
            210 * pixelsPerMm * SpineMetrics.estimateJitter,
          ),
        ),
      );
      expect(chosen, hasLength(1));
    });

    test('grows with the screen width up to a cap', () {
      expect(SpineMetrics.baseLengthFor(393), SpineMetrics.baseLength);
      expect(
        SpineMetrics.baseLengthFor(1200),
        SpineMetrics.baseLength * SpineMetrics.maxScreenFactor,
      );
    });
  });

  group('SpineColors', () {
    test('uses the cached spine color when the book has one', () {
      expect(
        SpineColors.of(_book(spineColor: 0xFF123456)),
        const Color(0xFF123456),
      );
    });

    test('falls back to the cover-less palette', () {
      expect(SpineColors.coverless, contains(SpineColors.of(_book())));
    });

    test('picks the same fallback color for the same book', () {
      expect(SpineColors.coverlessFor('abc'), SpineColors.coverlessFor('abc'));
    });

    test('spreads books over the whole palette', () {
      final used = {
        for (var i = 0; i < 200; i++) SpineColors.coverlessFor('book-$i'),
      };

      expect(used, SpineColors.coverless.toSet());
    });

    test('the palette matches the spec', () {
      expect(SpineColors.coverless.map((c) => c.toARGB32()), [
        0xFF3F4A6B,
        0xFF7FB39A,
        0xFFC0623E,
        0xFF8E5A7A,
        0xFFD6A93F,
        0xFF4E6E58,
      ]);
    });
  });
}
