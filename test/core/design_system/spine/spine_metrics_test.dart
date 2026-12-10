import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Book _book({String id = 'book-1', int? pageCount, int? spineColor}) => Book(
  id: id,
  title: 'Dune',
  authors: const ['Frank Herbert'],
  status: BookStatus.dong,
  pileId: 'main',
  addedAt: DateTime.utc(2026),
  pageCount: pageCount,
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

  group('thickness', () {
    test('follows the spec table', () {
      expect(SpineMetrics.thickness(100), 17.5);
      expect(SpineMetrics.thickness(300), 32.5);
      expect(SpineMetrics.thickness(600), 55);
    });

    test('clamps thin books to the minimum', () {
      expect(SpineMetrics.thickness(1), SpineMetrics.minThickness);
      expect(SpineMetrics.thickness(40), SpineMetrics.minThickness);
    });

    test('clamps very long books to the maximum', () {
      expect(SpineMetrics.thickness(700), SpineMetrics.maxThickness);
      expect(SpineMetrics.thickness(5000), SpineMetrics.maxThickness);
    });

    test('uses the default when the page count is unknown', () {
      expect(SpineMetrics.thickness(null), 28);
      expect(SpineMetrics.thickness(0), 28);
      expect(SpineMetrics.thickness(-12), 28);
    });

    test('grows with the page count', () {
      expect(
        SpineMetrics.thickness(200),
        lessThan(SpineMetrics.thickness(400)),
      );
    });
  });

  group('length', () {
    test('varies per book between 0.94 and 1.06', () {
      final factors = [
        for (var i = 0; i < 500; i++) SpineMetrics.lengthFactor('book-$i'),
      ];

      expect(factors, everyElement(inInclusiveRange(0.94, 1.06)));
      expect(factors.toSet().length, greaterThan(400));
    });

    test('is stable for a book', () {
      expect(
        SpineMetrics.lengthFactor('book-1'),
        SpineMetrics.lengthFactor('book-1'),
      );
    });

    test('scales the 280 px base with the screen width', () {
      expect(SpineMetrics.baseLengthFor(393), 280);
      expect(SpineMetrics.baseLengthFor(786), 560);
    });

    test('size combines length and thickness', () {
      final book = _book(pageCount: 300);

      expect(
        SpineMetrics.size(book, baseLength: 200),
        Size(200 * SpineMetrics.lengthFactor(book.id), 32.5),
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
