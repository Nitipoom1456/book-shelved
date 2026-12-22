import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/spine_aging.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:equatable/equatable.dart';

enum PileStatus { loading, ready, failure }

class PileState extends Equatable {
  const new({
    this.status = PileStatus.loading,
    this.pile = const [],
    this.asOf,
    this.landing,
    this.landingBought = false,
    this.scatter = const {},
    this.smashRequested = false,
    this.smashFrom,
    this.rearranging = false,
    this.arrangement = 0,
    this.overflow = const {},
    this.overflowCardClosed = false,
    this.sought,
    this.ringed,
  });

  final PileStatus status;
  final List<Book> pile;
  final DateTime? asOf;
  final String? landing;
  final bool landingBought;
  final Map<String, ScatterPosition> scatter;
  final bool smashRequested;
  final Map<String, ScatterPose>? smashFrom;
  final bool rearranging;
  final int arrangement;
  final Set<String> overflow;
  final bool overflowCardClosed;
  final String? sought;
  final String? ringed;

  List<Book> get stack => [
    for (final book in pile)
      if (!scatter.containsKey(book.id) && !overflow.contains(book.id)) book,
  ];

  List<Book> get spilled => [
    for (final book in pile)
      if (overflow.contains(book.id)) book,
  ]..sort(Book.byArrival);

  List<Book> get floor => [
    for (final book in pile)
      if (scatter.containsKey(book.id)) book,
  ];

  bool get scattered => scatter.isNotEmpty || smashFrom != null;

  bool get fullyScattered =>
      smashFrom != null || (stack.isEmpty && floor.isNotEmpty);

  bool get canArrange =>
      status == PileStatus.ready &&
      pile.isNotEmpty &&
      !smashRequested &&
      smashFrom == null &&
      !rearranging;

  bool get canSmash => canArrange && scatter.isEmpty;

  double get heightCentimeters => PileHeight.centimeters(pile);

  double ageOf(Book book) => switch (asOf) {
    final now? => SpineAging.of(book.dongSince, now),
    null => 0,
  };

  int daysOf(Book book) => switch (asOf) {
    final now? => book.daysInPile(now),
    null => 0,
  };

  PileState copyWith({
    PileStatus? status,
    List<Book>? pile,
    DateTime? asOf,
    String? Function()? landing,
    bool? landingBought,
    Map<String, ScatterPosition>? scatter,
    bool? smashRequested,
    Map<String, ScatterPose>? Function()? smashFrom,
    bool? rearranging,
    int? arrangement,
    Set<String>? overflow,
    bool? overflowCardClosed,
    String? Function()? sought,
    String? Function()? ringed,
  }) => PileState(
    status: status ?? this.status,
    pile: pile ?? this.pile,
    asOf: asOf ?? this.asOf,
    landing: landing == null ? this.landing : landing(),
    landingBought: landingBought ?? this.landingBought,
    scatter: scatter ?? this.scatter,
    smashRequested: smashRequested ?? this.smashRequested,
    smashFrom: smashFrom == null ? this.smashFrom : smashFrom(),
    rearranging: rearranging ?? this.rearranging,
    arrangement: arrangement ?? this.arrangement,
    overflow: overflow ?? this.overflow,
    overflowCardClosed: overflowCardClosed ?? this.overflowCardClosed,
    sought: sought == null ? this.sought : sought(),
    ringed: ringed == null ? this.ringed : ringed(),
  );

  @override
  List<Object?> get props => [
    status,
    pile,
    asOf,
    landing,
    landingBought,
    scatter,
    smashRequested,
    smashFrom,
    rearranging,
    arrangement,
    overflow,
    overflowCardClosed,
    sought,
    ringed,
  ];
}
