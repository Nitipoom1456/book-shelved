import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/monthly_summary/monthly_stats.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum MonthlySummaryStatus { loading, ready, failure }

class MonthlySummaryState extends Equatable {
  const new({this.status = MonthlySummaryStatus.loading, this.stats});

  final MonthlySummaryStatus status;
  final MonthlyStats? stats;

  @override
  List<Object?> get props => [status, stats];
}

class MonthlySummaryCubit extends Cubit<MonthlySummaryState> {
  new(this._books, {required this._month, this._now = DateTime.now})
    : super(const MonthlySummaryState());

  final BookRepository _books;
  final DateTime? _month;
  final DateTime Function() _now;

  Future<void> load() async {
    final month = _month;
    if (month == null) {
      emit(const MonthlySummaryState(status: MonthlySummaryStatus.failure));
      return;
    }
    try {
      final books = await _books.booksWithStatus(
        MonthlyReminders.libraryStatuses,
      );
      emit(
        MonthlySummaryState(
          status: MonthlySummaryStatus.ready,
          stats: MonthlyStats.of(month, books, _now),
        ),
      );
    } on Object {
      emit(const MonthlySummaryState(status: MonthlySummaryStatus.failure));
    }
  }
}
