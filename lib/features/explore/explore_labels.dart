import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_card.dart';

extension GenreLabel on ExploreGenre {
  String label(AppLocalizations l10n) => l10n.exploreGenre(name);
}

extension DirectionLabel on SwipeDirection {
  String label(AppLocalizations l10n) => switch (this) {
    SwipeDirection.skip => l10n.exploreSkip,
    SwipeDirection.have => l10n.exploreHave,
    SwipeDirection.want => l10n.exploreWant,
  };
}

extension ReasonLabel on ExploreReason {
  String label(AppLocalizations l10n) => switch (this) {
    RatedReason(:final title, :final stars) => l10n.exploreReasonRated(
      stars,
      title,
    ),
    SimilarReason(:final title) => l10n.exploreReasonSimilar(title),
    GenreReason(:final genre) => l10n.exploreReasonGenre(genre.label(l10n)),
    FavouriteReason() => l10n.exploreReasonFavourite,
  };
}
