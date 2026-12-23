import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/local_edits.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/reading_goal_repository.dart';
import 'package:drift/drift.dart';

class DriftReadingGoalRepository implements ReadingGoalRepository {
  new(this._database, {DateTime Function()? now})
    : _now = now ?? (() => DateTime.now().toUtc());

  final AppDatabase _database;
  final DateTime Function() _now;

  $GoalsTable get _goals => _database.goals;
  $PileSnapshotsTable get _snapshots => _database.pileSnapshots;

  Expression<bool> get _isLive =>
      _goals.deletedAt.isNull() & _goals.aside.not();

  @override
  Stream<ReadingGoal?> watchGoal() {
    final query = _database.select(_goals)
      ..where((_) => _isLive)
      ..orderBy([
        (g) => OrderingTerm.desc(g.createdAt),
        (g) => OrderingTerm.desc(g.id),
      ])
      ..limit(1);
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _toGoal(row),
    );
  }

  @override
  Future<void> setGoal(GoalPlan plan) => _database.transaction(() async {
    final now = _now();
    await _removeAll(now);
    await _database
        .into(_goals)
        .insert(
          GoalsCompanion.insert(
            id: newId(),
            targetKind: plan.kind,
            targetValue: plan.target.toDouble(),
            dueOn: CalendarDay.key(plan.dueOn),
            createdAt: now,
            updatedAt: Value(now.millisecondsSinceEpoch),
          ),
        );
  });

  @override
  Future<void> changeGoal(String id, GoalPlan plan) => _database.edit(
    _goals,
    _goals.id.equals(id) & _isLive,
    GoalsCompanion(
      targetKind: Value(plan.kind),
      targetValue: Value(plan.target.toDouble()),
      dueOn: Value(CalendarDay.key(plan.dueOn)),
    ),
    at: _now(),
  );

  @override
  Future<void> removeGoal() => _removeAll(_now());

  Future<void> _removeAll(DateTime at) => _database.edit(
    _goals,
    _isLive,
    GoalsCompanion(deletedAt: Value(at.millisecondsSinceEpoch)),
    at: at,
  );

  @override
  Stream<List<PileSnapshot>> watchSnapshots() {
    final query = _database.select(_snapshots)
      ..orderBy([(s) => OrderingTerm.asc(s.day)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          PileSnapshot(
            day: CalendarDay.parse(row.day),
            books: row.books,
            centimeters: row.centimeters,
          ),
      ],
    );
  }

  @override
  Future<void> recordSnapshot(PileSnapshot snapshot) => _database
      .into(_snapshots)
      .insertOnConflictUpdate(
        PileSnapshotsCompanion.insert(
          day: CalendarDay.key(snapshot.day),
          books: snapshot.books,
          centimeters: snapshot.centimeters,
        ),
      );

  static ReadingGoal _toGoal(GoalRow row) => ReadingGoal(
    id: row.id,
    plan: GoalPlan(
      kind: row.targetKind,
      target: row.targetValue.round(),
      dueOn: CalendarDay.parse(row.dueOn),
    ),
    createdAt: row.createdAt,
  );
}
