import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:equatable/equatable.dart';

enum PileStatus { loading, ready, failure }

class PileState extends Equatable {
  const new({
    this.status = PileStatus.loading,
    this.pile = const [],
    this.desk = const [],
  });

  final PileStatus status;
  final List<Book> pile;
  final List<Book> desk;

  double get heightCentimeters => PileHeight.centimeters(pile);

  PileState copyWith({
    PileStatus? status,
    List<Book>? pile,
    List<Book>? desk,
  }) => PileState(
    status: status ?? this.status,
    pile: pile ?? this.pile,
    desk: desk ?? this.desk,
  );

  @override
  List<Object?> get props => [status, pile, desk];
}
