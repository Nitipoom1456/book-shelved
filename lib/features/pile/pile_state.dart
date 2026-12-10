import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/design_system/spine/spine_aging.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:equatable/equatable.dart';

enum PileStatus { loading, ready, failure }

class PileState extends Equatable {
  const new({
    this.status = PileStatus.loading,
    this.pile = const [],
    this.desk = const [],
    this.asOf,
    this.landing,
  });

  final PileStatus status;
  final List<Book> pile;
  final List<Book> desk;
  final DateTime? asOf;
  final String? landing;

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
    DateTime? asOf,
    String? Function()? landing,
  }) => PileState(
    status: status ?? this.status,
    pile: pile ?? this.pile,
    desk: desk ?? this.desk,
    asOf: asOf ?? this.asOf,
    landing: landing == null ? this.landing : landing(),
  );

  @override
  List<Object?> get props => [status, pile, desk, asOf, landing];
}
