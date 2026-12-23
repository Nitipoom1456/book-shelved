import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:book_shelved/features/reading_goal/pile_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final wednesday = DateTime(2026, 12, 23);

  GoalProgress progress({
    required DateTime createdAt,
    GoalKind kind = GoalKind.books,
    int start = 40,
    int now = 33,
  }) => GoalProgress(
    goal: ReadingGoal(
      id: 'goal',
      plan: GoalPlan(kind: kind, target: 30, dueOn: DateTime(2027, 6)),
      createdAt: createdAt,
    ),
    start: start,
    now: now,
    today: wednesday,
  );

  PileSnapshot day(int month, int day, int books) => PileSnapshot(
    day: DateTime(2026, month, day),
    books: books,
    centimeters: books * 2.6,
  );

  test('a goal set today is one point, the pile as it is now', () {
    expect(
      PileHistory.weekly(
        progress(createdAt: DateTime(2026, 12, 23, 9), now: 40),
        [day(12, 23, 41)],
      ),
      [PilePoint(wednesday, 40)],
    );
  });

  test('each week ends on Sunday with its last known day', () {
    final points = PileHistory.weekly(
      progress(createdAt: DateTime(2026, 12, 2, 9)),
      [day(12, 2, 39), day(12, 4, 38), day(12, 7, 37), day(12, 23, 33)],
    );
    expect(points, [
      PilePoint(DateTime(2026, 12, 2), 40),
      PilePoint(DateTime(2026, 12, 6), 38),
      PilePoint(DateTime(2026, 12, 13), 37),
      PilePoint(DateTime(2026, 12, 20), 37),
      PilePoint(wednesday, 33),
    ]);
  });

  test('shows a few weeks before the goal, not the whole past', () {
    final points = PileHistory.weekly(
      progress(createdAt: DateTime(2026, 12, 21, 9)),
      [day(1, 5, 60), day(12, 1, 44)],
    );
    expect(points.first, PilePoint(DateTime(2026, 11), 60));
    expect(points[points.length - 2], PilePoint(DateTime(2026, 12, 21), 40));
    expect(points.last, PilePoint(wednesday, 33));
    expect(points, hasLength(10));
  });

  test('a device without history draws from the start to today', () {
    expect(
      PileHistory.weekly(progress(createdAt: DateTime(2026, 12, 2, 9)), []),
      [PilePoint(DateTime(2026, 12, 2), 40), PilePoint(wednesday, 33)],
    );
  });

  test('a height goal reads the centimeters', () {
    final points = PileHistory.weekly(
      progress(createdAt: DateTime(2026, 12, 14, 9), kind: GoalKind.height),
      [day(12, 15, 10)],
    );
    expect(points[1], PilePoint(DateTime(2026, 12, 20), 26));
  });
}
