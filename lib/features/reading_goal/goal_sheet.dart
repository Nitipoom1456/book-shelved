import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/reading_goal_repository.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/reading_goal/goal_copy.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:book_shelved/features/reading_goal/pile_history.dart';
import 'package:book_shelved/features/reading_goal/reading_goal_cubit.dart';
import 'package:book_shelved/features/reading_goal/widgets/goal_chart.dart';
import 'package:book_shelved/features/reading_goal/widgets/goal_form.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class GoalSheet extends StatefulWidget {
  const new({super.key});

  @override
  State<GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<GoalSheet> {
  bool _editing = false;
  bool _busy = false;
  bool _failed = false;

  Future<void> _run(Future<GoalOutcome> Function() action) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final goals = context.read<ReadingGoalCubit>();
    final outcome = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = outcome == GoalOutcome.failed;
      if (outcome == GoalOutcome.saved) _editing = false;
    });
    if (outcome != GoalOutcome.needsLifetime) return;
    await context.push<void>('/paywall');
    goals.forgetWanted();
  }

  Future<void> _save(GoalPlan plan) {
    final goals = context.read<ReadingGoalCubit>();
    final goal = goals.state.goal;
    final reached = goals.state.progress?.stage == GoalStage.reached;
    return _run(
      goal == null || reached
          ? () => goals.set(plan)
          : () => goals.change(goal.id, plan),
    );
  }

  Future<void> _remove() async {
    final goals = context.read<ReadingGoalCubit>();
    final l10n = context.l10n;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalRemoveTitle),
        content: Text(l10n.goalRemoveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.goalRemove),
          ),
        ],
      ),
    );
    if (sure ?? false) await _run(goals.remove);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final media = MediaQuery.of(context);
    final state = context.watch<ReadingGoalCubit>().state;
    final progress = state.progress;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        spacing.screenMargin,
        0,
        spacing.screenMargin,
        media.viewInsets.bottom + media.padding.bottom + spacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing.lg,
        children: [
          ...switch ((progress, state.now)) {
            (final progress?, _) when !_editing => [
              _Standing(progress: progress),
              _History(progress: progress),
              _EditButton(
                stage: progress.stage,
                onPressed: _busy ? null : () => setState(() => _editing = true),
              ),
              TextButton(
                onPressed: _busy ? null : _remove,
                child: Text(l10n.goalRemove),
              ),
            ],
            (_, final now?) when now.books == 0 => [
              _Heading(title: l10n.goalFormTitle, body: l10n.goalNothing),
            ],
            (_, final now?) => [
              _Heading(title: l10n.goalFormTitle, body: l10n.goalScope),
              GoalForm(
                now: now,
                today: state.today,
                plan: state.goal?.plan,
                locked: !state.unlocked,
                onSave: _busy ? null : _save,
              ),
            ],
            _ => [const Center(child: CircularProgressIndicator.adaptive())],
          },
          if (_failed)
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.detailSaveFailed,
                style: AppTypography.of(context).bodySecondary
                    .copyWith(color: colors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _EditButton extends StatelessWidget {
  const new({required this.stage, required this.onPressed});

  final GoalStage stage;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (stage) {
      GoalStage.going => OutlinedButton(
        onPressed: onPressed,
        child: Text(l10n.goalChange),
      ),
      GoalStage.reached => FilledButton(
        onPressed: onPressed,
        child: Text(l10n.goalNew),
      ),
      GoalStage.past => FilledButton(
        onPressed: onPressed,
        child: Text(l10n.goalNewDate),
      ),
    };
  }
}

class _Heading extends StatelessWidget {
  const new({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.of(context).sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: typography.displayTitle.copyWith(color: colors.textPrimary),
          ),
        ),
        Text(
          body,
          style: typography.body.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _Standing extends StatelessWidget {
  const new({required this.progress});

  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plan = progress.goal.plan;
    String amount(int value) => l10n.goalAmount(plan.kind, value);
    final now = amount(progress.now);
    final target = amount(progress.target);
    final (title, body) = switch (progress.stage) {
      GoalStage.going => (
        l10n.goalLeft(amount(progress.left)),
        l10n.goalPlan(
          target,
          DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
              .format(plan.dueOn),
          amount(progress.start),
        ),
      ),
      GoalStage.reached => (
        l10n.goalReachedTitle,
        l10n.goalReached(now, target),
      ),
      GoalStage.past => (l10n.goalPastTitle, l10n.goalPast(now, target)),
    };
    final grew =
        progress.stage == GoalStage.going && progress.now > progress.start;
    return _Heading(title: title, body: grew ? '$body ${l10n.goalGrew}' : body);
  }
}

class _History extends StatefulWidget {
  const new({required this.progress});

  final GoalProgress progress;

  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  late final Stream<List<PileSnapshot>> _snapshots = context
      .read<ReadingGoalRepository>()
      .watchSnapshots();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _snapshots,
    builder: (context, snapshots) => GoalChart(
      progress: widget.progress,
      points: PileHistory.weekly(widget.progress, snapshots.data ?? const []),
    ),
  );
}
