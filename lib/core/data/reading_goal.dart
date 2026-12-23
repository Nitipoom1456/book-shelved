import 'package:equatable/equatable.dart';

enum GoalKind { books, height }

abstract final class CalendarDay {
  static DateTime of(DateTime time) {
    final local = time.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static String key(DateTime day) =>
      '${'${day.year}'.padLeft(4, '0')}-${_two(day.month)}-${_two(day.day)}';

  static DateTime parse(String key) => of(DateTime.parse(key));

  static int between(DateTime from, DateTime to) =>
      _utc(to).difference(_utc(from)).inDays;

  static DateTime add(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  static DateTime _utc(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day);

  static String _two(int value) => '$value'.padLeft(2, '0');
}

class GoalPlan extends Equatable {
  const new({required this.kind, required this.target, required this.dueOn});

  final GoalKind kind;
  final int target;
  final DateTime dueOn;

  @override
  List<Object?> get props => [kind, target, dueOn];
}

class ReadingGoal extends Equatable {
  const new({required this.id, required this.plan, required this.createdAt});

  final String id;
  final GoalPlan plan;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, plan, createdAt];
}

class PileSnapshot extends Equatable {
  const new({
    required this.day,
    required this.books,
    required this.centimeters,
  });

  final DateTime day;
  final int books;
  final double centimeters;

  @override
  List<Object?> get props => [day, books, centimeters];
}
