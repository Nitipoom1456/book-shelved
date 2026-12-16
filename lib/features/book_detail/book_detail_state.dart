import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/spine_aging.dart';
import 'package:equatable/equatable.dart';

enum BookDetailStatus { loading, ready, notFound, failure }

enum BookDetailProblem { deskFull, saveFailed }

class BookDetailState extends Equatable {
  const new({
    required this.asOf,
    this.status = BookDetailStatus.loading,
    this.book,
    this.deskCount = 0,
    this.busy = false,
    this.problem,
    this.piles = const [],
    this.pileCounts = const {},
    this.purchased = false,
  });

  final DateTime asOf;
  final BookDetailStatus status;
  final Book? book;
  final int deskCount;
  final bool busy;
  final BookDetailProblem? problem;
  final List<Pile> piles;
  final Map<String, int> pileCounts;
  final bool purchased;

  bool get deskFull => deskCount >= deskCapacity;

  Pile? get pile {
    for (final pile in piles) {
      if (pile.id == book?.pileId) return pile;
    }
    return null;
  }

  List<Pile> get movableTo => switch ((book, pile)) {
    (
      Book(status: BookStatus.wish || BookStatus.dong || BookStatus.reading),
      final Pile current,
    ) =>
      [
        for (final other in piles)
          if (other.kind == current.kind) other,
      ],
    _ => const [],
  };

  List<Pile> get dongPiles => [
    for (final pile in piles)
      if (pile.kind == PileKind.dong) pile,
  ];

  int get daysInPile => book?.daysInPile(asOf) ?? 0;

  double get spineAge => switch (book) {
    Book(status: BookStatus.dong, :final dongSince) => SpineAging.of(
      dongSince,
      asOf,
    ),
    _ => 0,
  };

  BookDetailState copyWith({
    BookDetailStatus? status,
    Book? book,
    int? deskCount,
    bool? busy,
    BookDetailProblem? Function()? problem,
    List<Pile>? piles,
    Map<String, int>? pileCounts,
    bool? purchased,
  }) => BookDetailState(
    asOf: asOf,
    status: status ?? this.status,
    book: book ?? this.book,
    deskCount: deskCount ?? this.deskCount,
    busy: busy ?? this.busy,
    problem: problem == null ? this.problem : problem(),
    piles: piles ?? this.piles,
    pileCounts: pileCounts ?? this.pileCounts,
    purchased: purchased ?? this.purchased,
  );

  @override
  List<Object?> get props => [
    asOf,
    status,
    book,
    deskCount,
    busy,
    problem,
    piles,
    pileCounts,
    purchased,
  ];
}
