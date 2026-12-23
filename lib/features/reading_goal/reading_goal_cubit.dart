import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/reading_goal_repository.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum GoalOutcome { saved, needsLifetime, failed }

class ReadingGoalState extends Equatable {
  const new({
    required this.unlocked,
    required this.today,
    this.goal,
    this.now,
    this.start,
  });

  final bool unlocked;
  final DateTime today;
  final ReadingGoal? goal;
  final PileMeasure? now;
  final PileMeasure? start;

  GoalProgress? get progress => switch ((goal, start, now)) {
    (final goal?, final start?, final now?) when unlocked => GoalProgress.of(
      goal,
      start: start,
      now: now,
      today: today,
    ),
    _ => null,
  };

  @override
  List<Object?> get props => [unlocked, today, goal, now, start];
}

class ReadingGoalCubit extends Cubit<ReadingGoalState> {
  new({
    required this._books,
    required this._goals,
    required this._entitlements,
    this._clock = DateTime.now,
  }) : super(
         ReadingGoalState(
           unlocked: _entitlements.canSetReadingGoals,
           today: CalendarDay.of(_clock()),
         ),
       ) {
    _subscriptions = [
      _books.watchUnread().listen(_pileChanged, onError: (Object _) {}),
      _goals.watchGoal().listen(_goalChanged, onError: (Object _) {}),
      _entitlements.watch().skip(1).listen((_) => _entitlementChanged()),
    ];
    _lifecycle = AppLifecycleListener(onResume: _show);
  }

  final BookRepository _books;
  final ReadingGoalRepository _goals;
  final EntitlementService _entitlements;
  final DateTime Function() _clock;
  Future<void> Function()? _wanted;
  ReadingGoal? _goal;
  PileMeasure? _now;
  PileMeasure? _start;
  StreamSubscription<List<Book>>? _past;
  late final AppLifecycleListener _lifecycle;
  late final List<StreamSubscription<Object?>> _subscriptions;

  Future<GoalOutcome> set(GoalPlan plan) => _save(() => _goals.setGoal(plan));

  Future<GoalOutcome> change(String id, GoalPlan plan) =>
      _save(() => _goals.changeGoal(id, plan));

  Future<GoalOutcome> remove() async {
    try {
      await _goals.removeGoal();
      return GoalOutcome.saved;
    } on Object {
      return GoalOutcome.failed;
    }
  }

  void forgetWanted() {
    if (!_entitlements.canSetReadingGoals) _wanted = null;
  }

  Future<GoalOutcome> _save(Future<void> Function() write) async {
    if (!_entitlements.canSetReadingGoals) {
      _wanted = write;
      return GoalOutcome.needsLifetime;
    }
    _wanted = null;
    try {
      await write();
      return GoalOutcome.saved;
    } on Object {
      return GoalOutcome.failed;
    }
  }

  void _pileChanged(List<Book> unread) {
    _now = PileMeasure.of(unread);
    _show();
  }

  void _goalChanged(ReadingGoal? goal) {
    final moved = goal?.createdAt != _goal?.createdAt;
    _goal = goal;
    if (moved) {
      _past?.cancel().ignore();
      _past = null;
      _start = null;
      if (goal != null) {
        _past = _books.watchUnread(at: goal.createdAt).listen((unread) {
          _start = PileMeasure.of(unread);
          _show();
        }, onError: (Object _) {});
      }
    }
    _show();
  }

  void _entitlementChanged() {
    _show();
    if (_wanted case final wanted? when _entitlements.canSetReadingGoals) {
      _save(wanted).ignore();
    }
  }

  void _show() {
    if (isClosed) return;
    emit(
      ReadingGoalState(
        unlocked: _entitlements.canSetReadingGoals,
        today: CalendarDay.of(_clock()),
        goal: _goal,
        now: _now,
        start: _start,
      ),
    );
  }

  @override
  Future<void> close() async {
    _lifecycle.dispose();
    await Future.wait([
      for (final one in _subscriptions) one.cancel(),
      ?_past?.cancel(),
    ]);
    await super.close();
  }
}
