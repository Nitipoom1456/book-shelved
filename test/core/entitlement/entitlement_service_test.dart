import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/entitlement/theme_kind.dart';
import 'package:flutter_test/flutter_test.dart';

const _december = Season(startMonth: 12, startDay: 1, endMonth: 12, endDay: 31);

void main() {
  late LocalEntitlementService free;
  late LocalEntitlementService lifetime;

  setUp(() {
    free = LocalEntitlementService();
    lifetime = LocalEntitlementService(initial: Entitlement.lifetime);
  });

  tearDown(() async {
    await free.close();
    await lifetime.close();
  });

  group('piles', () {
    test('free has one pile of each kind', () {
      for (final kind in PileKind.values) {
        expect(free.maxPiles(kind), 1);
        expect(free.canCreatePile(kind, existing: 0), isTrue);
        expect(free.canCreatePile(kind, existing: 1), isFalse);
      }
    });

    test('lifetime has no pile limit', () {
      for (final kind in PileKind.values) {
        expect(lifetime.maxPiles(kind), isNull);
        expect(lifetime.canCreatePile(kind, existing: 1), isTrue);
        expect(lifetime.canCreatePile(kind, existing: 100), isTrue);
      }
    });
  });

  group('books per pile', () {
    test('free holds 50 books in a dong pile and 30 in a wish pile', () {
      expect(free.maxBooksPerPile(PileKind.dong), 50);
      expect(free.maxBooksPerPile(PileKind.wish), 30);
    });

    test('lifetime has no book limit', () {
      for (final kind in PileKind.values) {
        expect(lifetime.maxBooksPerPile(kind), isNull);
      }
    });
  });

  test('free has 12 Explore swipes a day, lifetime has no limit', () {
    expect(free.swipesPerDay, 12);
    expect(lifetime.swipesPerDay, isNull);
  });

  group('themes', () {
    const christmas = SeasonalTheme(_december);
    final midYear = DateTime(2026, 6, 15);
    final inSeason = DateTime(2026, 12, 14);

    test('free can use preset themes any time', () {
      expect(free.canUseTheme(const PresetTheme(), midYear), isTrue);
      expect(free.canUseTheme(const PresetTheme(), inSeason), isTrue);
    });

    test('free can use a seasonal theme only in its season', () {
      expect(free.canUseTheme(christmas, inSeason), isTrue);
      expect(free.canUseTheme(christmas, midYear), isFalse);
    });

    test('lifetime can use every theme any time', () {
      expect(lifetime.canUseTheme(const PresetTheme(), midYear), isTrue);
      expect(lifetime.canUseTheme(christmas, midYear), isTrue);
      expect(lifetime.canUseTheme(christmas, inSeason), isTrue);
    });

    test('custom themes are lifetime only', () {
      expect(free.canUseCustomTheme, isFalse);
      expect(lifetime.canUseCustomTheme, isTrue);
    });
  });

  test('sync is lifetime only', () {
    expect(free.canSync, isFalse);
    expect(lifetime.canSync, isTrue);
  });

  test('premium spines are lifetime only', () {
    expect(free.canUsePremiumSpines, isFalse);
    expect(lifetime.canUsePremiumSpines, isTrue);
  });

  test('reading goals are lifetime only', () {
    expect(free.canSetReadingGoals, isFalse);
    expect(lifetime.canSetReadingGoals, isTrue);
  });

  test('the home screen widget is lifetime only', () {
    expect(free.canUseHomeWidget, isFalse);
    expect(lifetime.canUseHomeWidget, isTrue);
  });

  test('answers follow the dev toggle', () {
    free.setForDevelopment(Entitlement.lifetime);

    expect(free.maxBooksPerPile(PileKind.dong), isNull);
    expect(free.canSync, isTrue);
  });
}
