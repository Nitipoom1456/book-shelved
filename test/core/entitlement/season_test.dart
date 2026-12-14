import 'package:book_shelved/core/entitlement/theme_kind.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('a season inside one year', () {
    const december = Season(
      startMonth: 12,
      startDay: 1,
      endMonth: 12,
      endDay: 31,
    );

    test('starts at midnight on its first local day', () {
      expect(december.contains(DateTime(2026, 11, 30, 23, 59)), isFalse);
      expect(december.contains(DateTime(2026, 12)), isTrue);
    });

    test('ends after its last local day', () {
      expect(december.contains(DateTime(2026, 12, 31, 23, 59)), isTrue);
      expect(december.contains(DateTime(2027)), isFalse);
    });

    test('reads a UTC moment on the local calendar', () {
      final firstMinuteLocal = DateTime(2026, 12);

      expect(december.contains(firstMinuteLocal.toUtc()), isTrue);
    });

    test('repeats every year', () {
      expect(december.contains(DateTime(2031, 12, 25)), isTrue);
    });
  });

  group('a season across the new year', () {
    const holidays = Season(
      startMonth: 12,
      startDay: 20,
      endMonth: 1,
      endDay: 5,
    );

    test('covers both ends of the year', () {
      expect(holidays.contains(DateTime(2026, 12, 20)), isTrue);
      expect(holidays.contains(DateTime(2027, 1, 5)), isTrue);
    });

    test('excludes the days outside it', () {
      expect(holidays.contains(DateTime(2026, 12, 19)), isFalse);
      expect(holidays.contains(DateTime(2027, 1, 6)), isFalse);
      expect(holidays.contains(DateTime(2027, 6)), isFalse);
    });
  });
}
