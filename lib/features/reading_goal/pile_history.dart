import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:equatable/equatable.dart';

class PilePoint extends Equatable {
  const new(this.day, this.amount);

  final DateTime day;
  final int amount;

  @override
  List<Object?> get props => [day, amount];
}

abstract final class PileHistory {
  static const weeksBefore = 8;

  static List<PilePoint> weekly(
    GoalProgress progress,
    List<PileSnapshot> snapshots,
  ) {
    final kind = progress.goal.plan.kind;
    final today = progress.today;
    final started = CalendarDay.of(progress.goal.createdAt);
    final points = <DateTime, int>{};
    if (snapshots.isNotEmpty) {
      final earliest = CalendarDay.add(started, -weeksBefore * 7);
      var sunday = _weekEnd(
        snapshots.first.day.isAfter(earliest) ? snapshots.first.day : earliest,
      );
      var next = 0;
      PileSnapshot? known;
      while (sunday.isBefore(today)) {
        while (next < snapshots.length &&
            !snapshots[next].day.isAfter(sunday)) {
          known = snapshots[next++];
        }
        if (known != null) {
          points[sunday] = PileMeasure(
            books: known.books,
            centimeters: known.centimeters,
          ).amount(kind);
        }
        sunday = CalendarDay.add(sunday, 7);
      }
    }
    if (started.isBefore(today)) points[started] = progress.start;
    points[today] = progress.now;
    return [
      for (final MapEntry(:key, :value) in points.entries)
        PilePoint(key, value),
    ]..sort((a, b) => a.day.compareTo(b.day));
  }

  static DateTime _weekEnd(DateTime day) =>
      CalendarDay.add(day, DateTime.sunday - day.weekday);
}
