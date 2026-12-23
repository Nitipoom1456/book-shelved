import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 23);

  GoalProgress progress({
    int start = 40,
    int now = 40,
    int target = 30,
    DateTime? dueOn,
    GoalKind kind = GoalKind.books,
  }) => GoalProgress(
    goal: ReadingGoal(
      id: 'goal',
      plan: GoalPlan(
        kind: kind,
        target: target,
        dueOn: dueOn ?? DateTime(2027, 6),
      ),
      createdAt: DateTime.utc(2026, 12),
    ),
    start: start,
    now: now,
    today: today,
  );

  test('the share is how much of the way down is done', () {
    expect(progress().share, 0);
    expect(progress(now: 39).share, closeTo(0.1, 1e-9));
    expect(progress(now: 31).share, closeTo(0.9, 1e-9));
    expect(progress(now: 30).share, 1);
    expect(progress(now: 12).share, 1);
  });

  test('a pile that grew since the start shows nothing, never less', () {
    final grown = progress(now: 52);
    expect(grown.share, 0);
    expect(grown.left, 22);
    expect(grown.stage, GoalStage.going);
  });

  test('a goal above where it started never divides by zero', () {
    expect(progress(start: 30, now: 34).share, 0);
    expect(progress(start: 20, now: 34).share, 0);
    expect(progress(start: 20, now: 30).share, 1);
    expect(progress(start: 0, now: 0, target: 0).share, 1);
  });

  test('buying more after reaching the goal opens it again', () {
    expect(progress(now: 30).stage, GoalStage.reached);
    expect(progress(now: 31).stage, GoalStage.going);
  });

  test('the due day still counts, the next one is past', () {
    expect(progress(dueOn: today).daysLeft, 0);
    expect(progress(dueOn: today).stage, GoalStage.going);
    final yesterday = DateTime(2026, 12, 22);
    expect(progress(dueOn: yesterday).stage, GoalStage.past);
    expect(progress(dueOn: yesterday, now: 30).stage, GoalStage.reached);
  });

  test('height counts in the centimeters people see', () {
    Book thick(double millimeters) => Book(
      id: '$millimeters',
      title: 'Thick',
      authors: const [],
      status: BookStatus.dong,
      pileId: Pile.defaultId,
      addedAt: DateTime.utc(2026),
      dimensions: BookDimensions(thicknessMm: millimeters),
    );
    final pile = PileMeasure.of([thick(12), thick(21)]);

    expect(pile.books, 2);
    expect(pile.centimeters, closeTo(3.3, 1e-9));
    expect(pile.amount(GoalKind.books), 2);
    expect(pile.amount(GoalKind.height), 3);
  });

  test('days are calendar days, whatever the hour', () {
    expect(
      CalendarDay.between(
        CalendarDay.of(DateTime(2026, 12, 23, 23, 59)),
        CalendarDay.of(DateTime(2026, 12, 24, 0, 1)),
      ),
      1,
    );
    expect(CalendarDay.parse('2027-06-01'), DateTime(2027, 6));
    expect(CalendarDay.key(DateTime(2027, 6)), '2027-06-01');
    expect(CalendarDay.add(DateTime(2026, 12, 31), 1), DateTime(2027));
  });
}
