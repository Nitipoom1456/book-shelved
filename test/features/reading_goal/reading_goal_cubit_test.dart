import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:book_shelved/features/reading_goal/reading_goal_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late AppDependencies deps;
  late StreamController<List<Book>> unread;
  late DateTime clock;

  final plan = GoalPlan(
    kind: GoalKind.books,
    target: 2,
    dueOn: DateTime(2026, 12, 24),
  );

  List<Book> pile(int count) => [
    for (var i = 0; i < count; i++)
      storedBook(const NewBook(title: 'Book'), id: '$i'),
  ];

  setUp(() {
    deps = AppDependencies();
    clock = DateTime(2026, 12, 23, 9);
    unread = StreamController<List<Book>>.broadcast();
    when(() => deps.books.watchUnread(at: any(named: 'at'))).thenAnswer(
      (call) => call.namedArguments[#at] == null
          ? unread.stream
          : Stream.value(pile(6)),
    );
  });

  ReadingGoalCubit build() => ReadingGoalCubit(
    books: deps.books,
    goals: deps.goals,
    entitlements: deps.entitlements,
    clock: () => clock,
  );

  Future<ReadingGoalCubit> start({bool lifetime = true}) async {
    if (lifetime) deps.entitlements.setForDevelopment(Entitlement.lifetime);
    final cubit = build();
    addTearDown(cubit.close);
    await pumpEventQueue();
    unread.add(pile(6));
    await pumpEventQueue();
    return cubit;
  }

  blocTest<ReadingGoalCubit, ReadingGoalState>(
    'follows the pile from the day the goal was set',
    setUp: () {
      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      deps.goals.goal = ReadingGoal(
        id: 'goal',
        plan: plan,
        createdAt: DateTime.utc(2026, 12),
      );
    },
    build: build,
    act: (cubit) async {
      await pumpEventQueue();
      unread.add(pile(5));
      await pumpEventQueue();
      unread.add(pile(2));
    },
    verify: (cubit) {
      verify(() => deps.books.watchUnread(at: DateTime.utc(2026, 12)))
          .called(1);
      final progress = cubit.state.progress!;
      expect((progress.start, progress.now), (6, 2));
      expect(progress.stage, GoalStage.reached);
    },
  );

  test('Lifetime saves, changes and removes at once', () async {
    final cubit = await start();

    expect(await cubit.set(plan), GoalOutcome.saved);
    await pumpEventQueue();
    expect(cubit.state.progress!.left, 4);

    final id = cubit.state.goal!.id;
    final later = GoalPlan(
      kind: GoalKind.books,
      target: 4,
      dueOn: DateTime(2027),
    );
    expect(await cubit.change(id, later), GoalOutcome.saved);
    await pumpEventQueue();
    expect((cubit.state.goal!.id, cubit.state.progress!.left), (id, 2));

    expect(await cubit.remove(), GoalOutcome.saved);
    await pumpEventQueue();
    expect(cubit.state.progress, isNull);
  });

  test('a free goal waits for Lifetime, and is saved once', () async {
    final cubit = await start(lifetime: false);
    expect(await cubit.set(plan), GoalOutcome.needsLifetime);
    expect(deps.goals.goal, isNull);

    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();
    expect(cubit.state.progress?.goal.plan, plan);

    await cubit.remove();
    deps.entitlements
      ..setForDevelopment(Entitlement.free)
      ..setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();
    expect(deps.goals.goal, isNull);
  });

  test('leaving the paywall without buying forgets the goal', () async {
    final cubit = await start(lifetime: false);
    await cubit.set(plan);
    cubit.forgetWanted();
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();

    expect(deps.goals.goal, isNull);
  });

  test('losing Lifetime hides the progress and keeps the goal', () async {
    final cubit = await start();
    await cubit.set(plan);
    deps.entitlements.setForDevelopment(Entitlement.free);
    await pumpEventQueue();

    expect(cubit.state.progress, isNull);
    expect(cubit.state.goal?.plan, plan);
  });

  test('a new day is seen when the app comes back', () async {
    final cubit = await start();
    await cubit.set(plan);
    await pumpEventQueue();
    expect(cubit.state.progress!.stage, GoalStage.going);

    clock = DateTime(2026, 12, 25, 7);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(binding.handleAppLifecycleStateChanged);
    await pumpEventQueue();
    expect(cubit.state.progress!.stage, GoalStage.past);
  });

  test('a save that fails says so', () async {
    final cubit = await start();
    deps.goals.error = Exception('disk full');

    expect(await cubit.set(plan), GoalOutcome.failed);
    expect(await cubit.remove(), GoalOutcome.failed);
  });
}
