import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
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
    this.desk = const [],
    this.deskLoaded = false,
    this.asOf,
    this.landing,
    this.scatter = const {},
    this.smashRequested = false,
    this.smashFrom,
    this.rearranging = false,
    this.arrangement = 0,
  });

  final PileStatus status;
  final List<Book> pile;
  final List<Book> desk;
  final bool deskLoaded;
  final DateTime? asOf;
  final String? landing;
  final Map<String, ScatterPosition> scatter;
  final bool smashRequested;
  final Map<String, ScatterPose>? smashFrom;
  final bool rearranging;
  final int arrangement;

  List<Book> get stack => [
    for (final book in pile)
      if (!scatter.containsKey(book.id)) book,
  ];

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

  bool get deskFull => desk.length >= deskCapacity;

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
    List<Book>? desk,
    bool? deskLoaded,
    DateTime? asOf,
    String? Function()? landing,
    Map<String, ScatterPosition>? scatter,
    bool? smashRequested,
    Map<String, ScatterPose>? Function()? smashFrom,
    bool? rearranging,
    int? arrangement,
  }) => PileState(
    status: status ?? this.status,
    pile: pile ?? this.pile,
    desk: desk ?? this.desk,
    deskLoaded: deskLoaded ?? this.deskLoaded,
    asOf: asOf ?? this.asOf,
    landing: landing == null ? this.landing : landing(),
    scatter: scatter ?? this.scatter,
    smashRequested: smashRequested ?? this.smashRequested,
    smashFrom: smashFrom == null ? this.smashFrom : smashFrom(),
    rearranging: rearranging ?? this.rearranging,
    arrangement: arrangement ?? this.arrangement,
  );

  @override
  List<Object?> get props => [
    status,
    pile,
    desk,
    deskLoaded,
    asOf,
    landing,
    scatter,
    smashRequested,
    smashFrom,
    rearranging,
    arrangement,
  ];
}
