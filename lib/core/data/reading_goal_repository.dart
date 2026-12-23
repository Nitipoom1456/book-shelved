import 'package:book_shelved/core/data/reading_goal.dart';

abstract interface class ReadingGoalRepository {
  Stream<ReadingGoal?> watchGoal();

  Future<void> setGoal(GoalPlan plan);

  Future<void> changeGoal(String id, GoalPlan plan);

  Future<void> removeGoal();

  Stream<List<PileSnapshot>> watchSnapshots();

  Future<void> recordSnapshot(PileSnapshot snapshot);
}
