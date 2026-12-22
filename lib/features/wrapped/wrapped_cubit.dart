import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum WrappedStatus { loading, ready, failure }

class WrappedState extends Equatable {
  const new({this.status = WrappedStatus.loading, this.stats});

  final WrappedStatus status;
  final WrappedStats? stats;

  @override
  List<Object?> get props => [status, stats];
}

class WrappedCubit extends Cubit<WrappedState> {
  new(this._books, {required this.year, this._now = DateTime.now})
    : super(const WrappedState());

  final BookRepository _books;
  final int year;
  final DateTime Function() _now;

  Future<void> load() async {
    try {
      final books = await _books.booksWithStatus(
        MonthlyReminders.libraryStatuses,
      );
      emit(
        WrappedState(
          status: WrappedStatus.ready,
          stats: WrappedStats.of(year, books, _now),
        ),
      );
    } on Object {
      emit(const WrappedState(status: WrappedStatus.failure));
    }
  }
}

class WrappedArchiveState extends Equatable {
  const new({
    this.status = WrappedStatus.loading,
    this.years = const [],
    this.openYear,
  });

  final WrappedStatus status;
  final List<WrappedYear> years;
  final int? openYear;

  @override
  List<Object?> get props => [status, years, openYear];
}

class WrappedArchiveCubit extends Cubit<WrappedArchiveState> {
  new(this._books, {required this._openYear, this._now = DateTime.now})
    : super(const WrappedArchiveState());

  final BookRepository _books;
  final int? _openYear;
  final DateTime Function() _now;

  Future<void> load() async {
    try {
      final books = await _books.booksWithStatus(
        MonthlyReminders.libraryStatuses,
      );
      final thisYear = _now().year;
      emit(
        WrappedArchiveState(
          status: WrappedStatus.ready,
          openYear: _openYear,
          years: [
            for (final year in WrappedStats.years(books, _now))
              if (year.year < thisYear || year.year == _openYear) year,
          ],
        ),
      );
    } on Object {
      emit(const WrappedArchiveState(status: WrappedStatus.failure));
    }
  }
}
