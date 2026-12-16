import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/l10n/l10n.dart';

extension PileLabel on Pile {
  String label(AppLocalizations l10n) {
    if (!isDefault || name != kind.defaultPileName) return name;
    return switch (kind) {
      PileKind.dong => l10n.pileMainName,
      PileKind.wish => l10n.pileWishlistName,
    };
  }

  String kindLabel(AppLocalizations l10n) => switch (kind) {
    PileKind.dong => l10n.pileKindDong,
    PileKind.wish => l10n.pileKindWish,
  };
}
