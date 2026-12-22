import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:equatable/equatable.dart';

enum PilesStatus { loading, ready, failure }

class PilesState extends Equatable {
  const new({
    this.status = PilesStatus.loading,
    this.piles = const [],
    this.counts = const {},
    this.currentId,
    this.landing,
    this.landingBought = false,
    this.shelfShown = false,
    this.sought,
  });

  final PilesStatus status;
  final List<Pile> piles;
  final Map<String, int> counts;
  final String? currentId;
  final Book? landing;
  final bool landingBought;
  final bool shelfShown;
  final Book? sought;

  Pile? get current {
    for (final pile in piles) {
      if (pile.id == currentId) return pile;
    }
    return piles.firstOrNull;
  }

  int get shelfIndex => piles.length;

  int get currentIndex {
    if (shelfShown) return shelfIndex;
    final index = piles.indexWhere((pile) => pile.id == currentId);
    return index < 0 ? 0 : index;
  }

  int countOf(String pileId) => counts[pileId] ?? 0;

  List<Pile> ofKind(PileKind kind) => [
    for (final pile in piles)
      if (pile.kind == kind) pile,
  ];

  PilesState copyWith({
    PilesStatus? status,
    List<Pile>? piles,
    Map<String, int>? counts,
    String? currentId,
    Book? Function()? landing,
    bool? landingBought,
    bool? shelfShown,
    Book? Function()? sought,
  }) => PilesState(
    status: status ?? this.status,
    piles: piles ?? this.piles,
    counts: counts ?? this.counts,
    currentId: currentId ?? this.currentId,
    landing: landing == null ? this.landing : landing(),
    landingBought: landingBought ?? this.landingBought,
    shelfShown: shelfShown ?? this.shelfShown,
    sought: sought == null ? this.sought : sought(),
  );

  @override
  List<Object?> get props => [
    status,
    piles,
    counts,
    currentId,
    landing,
    landingBought,
    shelfShown,
    sought,
  ];
}
