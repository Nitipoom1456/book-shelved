import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_reading_goal_repository.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftReadingGoalRepository goals;
  late DateTime clock;

  final byJune = GoalPlan(
    kind: GoalKind.books,
    target: 30,
    dueOn: DateTime(2027, 6),
  );

  setUp(() {
    clock = DateTime.utc(2026, 12, 23, 9);
    database = AppDatabase(NativeDatabase.memory());
    goals = DriftReadingGoalRepository(database, now: () => clock);
  });

  tearDown(() => database.close());

  Future<void> hold(String id, DateTime createdAt, {bool aside = false}) =>
      database
          .into(database.goals)
          .insert(
            GoalsCompanion.insert(
              id: id,
              targetKind: GoalKind.books,
              targetValue: 10,
              dueOn: '2027-01-01',
              createdAt: createdAt,
              aside: Value(aside),
            ),
          );

  test('a goal keeps its target, its calendar day and its start', () async {
    await goals.setGoal(byJune);

    final goal = (await goals.watchGoal().first)!;
    expect(goal.plan, byJune);
    expect(goal.createdAt, clock);
    final row = await database.select(database.goals).getSingle();
    expect((row.dueOn, row.unsent), ('2027-06-01', true));
  });

  test('changing a goal keeps where it started', () async {
    await goals.setGoal(byJune);
    final before = (await goals.watchGoal().first)!;
    clock = clock.add(const Duration(days: 40));
    final lower = GoalPlan(
      kind: GoalKind.height,
      target: 50,
      dueOn: DateTime(2027, 8, 31),
    );

    await goals.changeGoal(before.id, lower);

    final after = (await goals.watchGoal().first)!;
    expect(after.plan, lower);
    expect((after.id, after.createdAt), (before.id, before.createdAt));
  });

  test('the newest goal counts when two devices each made one', () async {
    await hold('older', DateTime.utc(2026, 5));
    await hold('newer', DateTime.utc(2026, 6));
    await hold('aside', DateTime.utc(2026, 7), aside: true);

    expect((await goals.watchGoal().first)!.id, 'newer');
  });

  test('a new goal deletes every older one', () async {
    await hold('older', DateTime.utc(2026, 5));
    await hold('newer', DateTime.utc(2026, 6));

    await goals.setGoal(byJune);

    final live = database.select(database.goals)
      ..where((goal) => goal.deletedAt.isNull());
    expect((await live.getSingle()).createdAt, clock);
  });

  test('removing a goal never brings an older one back', () async {
    await hold('older', DateTime.utc(2026, 5));
    await hold('newer', DateTime.utc(2026, 6));

    await goals.removeGoal();

    expect(await goals.watchGoal().first, isNull);
    final rows = await database.select(database.goals).get();
    expect(rows.map((row) => (row.deletedAt != null, row.unsent)), [
      (true, true),
      (true, true),
    ]);
  });

  test('a new goal takes the place of every other', () async {
    await hold('older', DateTime.utc(2026, 5));
    await hold('newer', DateTime.utc(2026, 6));

    await goals.setGoal(byJune);
    await goals.removeGoal();

    expect(await goals.watchGoal().first, isNull);
  });

  test('one snapshot a day, the last one wins', () async {
    final day = DateTime(2026, 12, 23);
    PileSnapshot at(DateTime day, int books) =>
        PileSnapshot(day: day, books: books, centimeters: books * 2.5);

    await goals.recordSnapshot(at(day.add(const Duration(days: 1)), 8));
    await goals.recordSnapshot(at(day, 10));
    await goals.recordSnapshot(at(day, 9));

    expect(await goals.watchSnapshots().first, [
      at(day, 9),
      at(day.add(const Duration(days: 1)), 8),
    ]);
  });
}
