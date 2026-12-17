import 'package:book_shelved/core/design_system/themes/christmas/christmas_snow_cap.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_tree.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const double _full = ChristmasSnowCap.maxHeight;
const double _grown = ChristmasSnowCap.growSeconds;

void main() {
  group('SnowCapTimeline', () {
    test('starts growing at the first restart', () {
      final cap = SnowCapTimeline()..restart('a', now: 100, calm: false);

      expect(cap.height(100, calm: false), 0);
      expect(cap.height(100 + _grown, calm: false), _full);
    });

    test('keeps growing while the key stays the same', () {
      final cap = SnowCapTimeline()
        ..restart('a', now: 0, calm: false)
        ..restart('a', now: _grown, calm: false);

      expect(cap.height(_grown, calm: false), _full);
    });

    test('falls off and grows again when the key changes', () {
      final cap = SnowCapTimeline()
        ..restart('a', now: 0, calm: false)
        ..restart('b', now: _grown, calm: false);

      expect(cap.height(_grown, calm: false), 0);
      expect(cap.height(_grown * 2, calm: false), _full);
    });

    test('is full and still when calm', () {
      final cap = SnowCapTimeline()
        ..restart('a', now: 0, calm: true)
        ..restart('b', now: 3, calm: true);

      expect(cap.height(3, calm: true), _full);
    });
  });

  group('ChristmasGifts.layout', () {
    const size = Size(393, ChristmasGifts.height);

    test('stands the gifts on the floor, clear of the bottom book', () {
      const clear = 150.0;
      final middle = Rect.fromLTRB(
        size.width / 2 - clear,
        0,
        size.width / 2 + clear,
        size.height,
      );
      final gifts = ChristmasGifts.layout(size, clear);

      expect(gifts, hasLength(3));
      for (final gift in gifts) {
        expect(gift.overlaps(middle), isFalse, reason: '$gift');
        expect(gift.bottom, lessThanOrEqualTo(size.height));
        expect(gift.left, greaterThanOrEqualTo(0));
        expect(gift.right, lessThanOrEqualTo(size.width));
      }
    });

    test('leaves the gifts out when the book fills the floor', () {
      expect(ChristmasGifts.layout(size, size.width / 2 - 10), isEmpty);
    });
  });

  group('ChristmasTreeRow', () {
    test('runs the garland down one way, then back the other', () {
      const spine = Size(280, 30);
      final even = ChristmasTreeRow.garland(spine, 0);
      final odd = ChristmasTreeRow.garland(spine, 1);

      expect(even.first.dx, 0);
      expect(even.last.dx, spine.width);
      expect(odd.first.dx, spine.width);
      expect(odd.last.dx, 0);
      expect(even.last.dy, greaterThan(even.first.dy));
    });

    test('hangs baubles between the bulbs, never on one', () {
      for (final id in ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h']) {
        for (final bulbs in [2, 3, 5, 7]) {
          final hooks = ChristmasTreeRow.baubles(id, bulbs);
          expect(hooks.toSet(), hasLength(hooks.length));
          for (final hook in hooks) {
            expect(hook.isEven, isTrue);
            expect(hook, inExclusiveRange(0, 2 * bulbs));
          }
        }
      }
    });
  });
}
