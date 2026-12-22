import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ShelfRow extends Equatable {
  const new({
    required this.year,
    this.finished = const [],
    this.resting = const [],
  });

  final int year;
  final List<Book> finished;
  final List<Book> resting;

  static List<ShelfRow> group(List<Book> books) {
    final finished = <int, List<Book>>{};
    final resting = <int, List<Book>>{};
    for (final book in books) {
      final year = (book.finishedAt ?? book.addedAt).toLocal().year;
      switch (book.status) {
        case BookStatus.finished:
          (finished[year] ??= []).add(book);
        case BookStatus.dnf:
          (resting[year] ??= []).add(book);
        case BookStatus.wish || BookStatus.dong || BookStatus.reading:
          break;
      }
    }
    final years = {...finished.keys, ...resting.keys}.toList()
      ..sort((a, b) => b.compareTo(a));
    return [
      for (final year in years)
        ShelfRow(
          year: year,
          finished: finished[year] ?? const [],
          resting: resting[year] ?? const [],
        ),
    ];
  }

  @override
  List<Object?> get props => [year, finished, resting];
}

class ShelfState extends Equatable {
  const new({this.rows = const [], this.loaded = false, this.failed = false});

  final List<ShelfRow> rows;
  final bool loaded;
  final bool failed;

  int get finishedCount =>
      rows.fold(0, (count, row) => count + row.finished.length);

  int get restingCount =>
      rows.fold(0, (count, row) => count + row.resting.length);

  int? get firstYear => rows.lastOrNull?.year;

  bool get empty => rows.isEmpty;

  @override
  List<Object?> get props => [rows, loaded, failed];
}

class ShelfCubit extends Cubit<ShelfState> {
  new({required BookRepository books}) : super(const ShelfState()) {
    _subscription = books.watchShelf().listen(
      (books) => emit(ShelfState(rows: ShelfRow.group(books), loaded: true)),
      onError: (Object _) =>
          emit(ShelfState(rows: state.rows, loaded: true, failed: true)),
    );
  }

  late final StreamSubscription<List<Book>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
