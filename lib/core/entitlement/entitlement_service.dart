import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/theme_kind.dart';

abstract base class EntitlementService {
  Entitlement get current;

  Stream<Entitlement> watch();

  Future<void> close();

  bool get _lifetime => current == Entitlement.lifetime;

  int? maxPiles(PileKind kind) => _lifetime ? null : 1;

  bool canCreatePile(PileKind kind, {required int existing}) {
    final max = maxPiles(kind);
    return max == null || existing < max;
  }

  int? maxBooksPerPile(PileKind kind) => _lifetime
      ? null
      : switch (kind) {
          PileKind.dong => 50,
          PileKind.wish => 30,
        };

  int? get swipesPerDay => _lifetime ? null : 12;

  bool canUseTheme(ThemeKind theme, DateTime now) =>
      _lifetime ||
      switch (theme) {
        PresetTheme() => true,
        SeasonalTheme(:final season) => season.contains(now),
        CustomThemeKind() => canUseCustomTheme,
      };

  bool get canUseCustomTheme => _lifetime;

  bool get canSync => _lifetime;

  bool get canUsePremiumSpines => _lifetime;

  bool get canSetReadingGoals => _lifetime;

  bool get canUseHomeWidget => _lifetime;
}
