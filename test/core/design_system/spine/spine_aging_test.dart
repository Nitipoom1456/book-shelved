import 'package:book_shelved/core/design_system/spine/spine_aging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);
  double ageAfter(int days) =>
      SpineAging.of(now.subtract(Duration(days: days)), now);

  group('age curve', () {
    test('stays clean for the first 30 days', () {
      expect(ageAfter(0), 0);
      expect(ageAfter(30), 0);
    });

    test('starts to show right after 30 days', () {
      expect(ageAfter(31), greaterThan(0));
    });

    test('is fully aged at 2 years and stays there', () {
      expect(ageAfter(730), 1);
      expect(ageAfter(3650), 1);
    });

    test('changes faster early than late', () {
      const halfway = (30 + 730) ~/ 2;
      expect(ageAfter(halfway), greaterThan(0.5));
      final early = ageAfter(130) - ageAfter(30);
      final late = ageAfter(730) - ageAfter(630);
      expect(early, greaterThan(late));
    });

    test('only grows with time', () {
      var previous = 0.0;
      for (var days = 0; days <= 800; days += 10) {
        final age = ageAfter(days);
        expect(age, greaterThanOrEqualTo(previous));
        previous = age;
      }
    });

    test('a date in the future counts as clean', () {
      expect(SpineAging.of(now.add(const Duration(days: 5)), now), 0);
    });
  });

  group('dust', () {
    const size = Size(280, 32);

    test('is the same for the same seed', () {
      expect(SpineAging.dust(7, size), SpineAging.dust(7, size));
      expect(SpineAging.dust(7, size), isNot(SpineAging.dust(8, size)));
    });

    test('has a speck for every step of age, placed on the top edge', () {
      final specks = SpineAging.dust(7, size);
      expect(specks, hasLength(SpineAging.maxDustSpecks));
      for (final speck in specks) {
        expect(speck.center.dx, inInclusiveRange(0, size.width));
        expect(speck.center.dy, inInclusiveRange(0, SpineAging.dustBand));
        expect(
          speck.radius,
          inInclusiveRange(
            SpineAging.minSpeckRadius,
            SpineAging.maxSpeckRadius,
          ),
        );
      }
    });
  });
}
