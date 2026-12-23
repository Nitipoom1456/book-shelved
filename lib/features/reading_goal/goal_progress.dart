import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:equatable/equatable.dart';

class PileMeasure extends Equatable {
  const new({required this.books, required this.centimeters});

  factory of(Iterable<Book> books) => PileMeasure(
    books: books.length,
    centimeters: PileHeight.centimeters(books),
  );

  final int books;
  final double centimeters;

  int amount(GoalKind kind) => switch (kind) {
    GoalKind.books => books,
    GoalKind.height => centimeters.round(),
  };

  @override
  List<Object?> get props => [books, centimeters];
}

enum GoalStage { going, reached, past }

class GoalProgress extends Equatable {
  const new({
    required this.goal,
    required this.start,
    required this.now,
    required this.today,
  });

  factory of(
    ReadingGoal goal, {
    required PileMeasure start,
    required PileMeasure now,
    required DateTime today,
  }) => GoalProgress(
    goal: goal,
    start: start.amount(goal.plan.kind),
    now: now.amount(goal.plan.kind),
    today: today,
  );

  final ReadingGoal goal;
  final int start;
  final int now;
  final DateTime today;

  int get target => goal.plan.target;

  int get left => now > target ? now - target : 0;

  int get daysLeft => CalendarDay.between(today, goal.plan.dueOn);

  double get share {
    if (left == 0) return 1;
    if (start <= target) return 0;
    return ((start - now) / (start - target)).clamp(0, 1).toDouble();
  }

  GoalStage get stage {
    if (left == 0) return GoalStage.reached;
    return daysLeft < 0 ? GoalStage.past : GoalStage.going;
  }

  @override
  List<Object?> get props => [goal, start, now, today];
}
