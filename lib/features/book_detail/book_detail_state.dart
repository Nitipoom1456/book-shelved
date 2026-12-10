import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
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
  });

  final DateTime asOf;
  final BookDetailStatus status;
  final Book? book;
  final int deskCount;
  final bool busy;
  final BookDetailProblem? problem;

  bool get deskFull => deskCount >= deskCapacity;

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
  }) => BookDetailState(
    asOf: asOf,
    status: status ?? this.status,
    book: book ?? this.book,
    deskCount: deskCount ?? this.deskCount,
    busy: busy ?? this.busy,
    problem: problem == null ? this.problem : problem(),
  );

  @override
  List<Object?> get props => [asOf, status, book, deskCount, busy, problem];
}
