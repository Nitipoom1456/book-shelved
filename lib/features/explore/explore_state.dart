import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:equatable/equatable.dart';

enum ExploreStage { loading, picking, ready }

class SwipeStep extends Equatable {
  const new({
    required this.card,
    required this.direction,
    this.swipeId,
    this.added,
  });

  final ExploreCard card;
  final SwipeDirection direction;
  final String? swipeId;
  final Book? added;

  @override
  List<Object?> get props => [card, direction, swipeId, added];
}

class ExploreState extends Equatable {
  const new({
    this.stage = ExploreStage.loading,
    this.picked = const {},
    this.cards = const [],
    this.perDay,
    this.used = 0,
    this.offline = false,
    this.busy = false,
    this.last,
    this.duplicate,
    this.wished = const [],
    this.leaving,
    this.failures = 0,
    this.piles = const [],
    this.openedOn = Pile.defaultWishId,
  });

  static const genresNeeded = 3;

  final ExploreStage stage;
  final Set<ExploreGenre> picked;
  final List<ExploreCard> cards;
  final int? perDay;
  final int used;
  final bool offline;
  final bool busy;
  final SwipeStep? last;
  final Book? duplicate;
  final List<Book> wished;
  final AddBookResult? leaving;
  final int failures;
  final List<Pile> piles;
  final String openedOn;

  bool get genresPicked => picked.length == genresNeeded;

  int? get left => switch (perDay) {
    final perDay? => math.max(0, perDay - used),
    null => null,
  };

  bool get limitReached => left == 0;

  ExploreCard? get top => limitReached ? null : cards.firstOrNull;

  ExploreCard? get next => left == 1 ? null : cards.skip(1).firstOrNull;

  bool get canUndo => !busy && last?.swipeId != null;

  Pile? get wishPile {
    final wishes = piles.where((pile) => pile.kind == PileKind.wish);
    return wishes.where((pile) => pile.id == openedOn).firstOrNull ??
        wishes.where((pile) => pile.id == Pile.defaultWishId).firstOrNull;
  }

  Pile? get mainPile =>
      piles.where((pile) => pile.id == Pile.defaultId).firstOrNull;

  AddBookResult? get result =>
      leaving ??
      switch (wished.lastOrNull) {
        final book? => (book: book, outcome: AddBookOutcome.added),
        null => null,
      };

  ExploreState copyWith({
    ExploreStage? stage,
    Set<ExploreGenre>? picked,
    List<ExploreCard>? cards,
    int? Function()? perDay,
    int? used,
    bool? offline,
    bool? busy,
    SwipeStep? Function()? last,
    Book? Function()? duplicate,
    List<Book>? wished,
    AddBookResult? leaving,
    int? failures,
    List<Pile>? piles,
  }) => ExploreState(
    stage: stage ?? this.stage,
    picked: picked ?? this.picked,
    cards: cards ?? this.cards,
    perDay: perDay == null ? this.perDay : perDay(),
    used: used ?? this.used,
    offline: offline ?? this.offline,
    busy: busy ?? this.busy,
    last: last == null ? this.last : last(),
    duplicate: duplicate == null ? this.duplicate : duplicate(),
    wished: wished ?? this.wished,
    leaving: leaving ?? this.leaving,
    failures: failures ?? this.failures,
    piles: piles ?? this.piles,
    openedOn: openedOn,
  );

  @override
  List<Object?> get props => [
    stage,
    picked,
    cards,
    perDay,
    used,
    offline,
    busy,
    last,
    duplicate,
    wished,
    leaving,
    failures,
    piles,
    openedOn,
  ];
}
