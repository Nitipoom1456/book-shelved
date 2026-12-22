import 'dart:async';

import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/monthly_summary/monthly_copy.dart';
import 'package:book_shelved/features/monthly_summary/monthly_stats.dart';
import 'package:book_shelved/features/monthly_summary/monthly_summary_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class MonthlySummarySheet extends StatelessWidget {
  const new({required this.month, this.now = DateTime.now, super.key});

  final DateTime? month;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = MonthlySummaryCubit(
          context.read<BookRepository>(),
          month: month,
          now: now,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: const _Summary(),
    );
  }
}

class _Summary extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final state = context.watch<MonthlySummaryCubit>().state;
    final stats = state.stats;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          spacing.screenMargin,
          0,
          spacing.screenMargin,
          spacing.xl,
        ),
        child: switch ((state.status, stats)) {
          (MonthlySummaryStatus.ready, final stats?) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing.xl,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing.sm,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.monthlyTitleOf(stats),
                      style: typography.displayTitle.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    stats.active
                        ? l10n.monthlyBodyOf(stats)
                        : l10n.monthlyQuiet,
                    style: typography.body.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _Count(value: stats.added, label: l10n.monthlyAdded),
                  ),
                  Expanded(
                    child: _Count(
                      value: stats.finished,
                      label: l10n.monthlyFinishedLabel,
                    ),
                  ),
                ],
              ),
              _HeightChange(stats: stats),
            ],
          ),
          (MonthlySummaryStatus.failure, _) => Text(
            l10n.monthlyLoadFailed,
            style: typography.body.copyWith(color: colors.textSecondary),
          ),
          _ => const Center(child: CircularProgressIndicator.adaptive()),
        },
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const new({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            NumberFormat.decimalPattern(locale).format(value),
            style: typography.heroNumber.copyWith(color: colors.textPrimary),
          ),
          Text(
            label.toUpperCase(),
            style: typography
                .labelCapsFor(Localizations.localeOf(context))
                .copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _HeightChange extends StatelessWidget {
  const new({required this.stats});

  final MonthlyStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final shorter = stats.shorterCentimeters;
    final change = switch (shorter) {
      > 0 => l10n.monthlyShorter(shorter),
      < 0 => l10n.monthlyTaller(-shorter),
      _ => l10n.monthlySameHeight,
    };
    final range = l10n.monthlyHeightRange(
      stats.heightBefore.round(),
      stats.heightAfter.round(),
    );
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing.sm,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.monthlyHeight.toUpperCase(),
                  style: typography
                      .labelCapsFor(Localizations.localeOf(context))
                      .copyWith(color: colors.textSecondary),
                ),
              ),
              Text(
                range,
                style: typography.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          ExcludeSemantics(child: _Bar(stats: stats)),
          Text(
            change,
            style: typography.body.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const new({required this.stats});

  final MonthlyStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final before = stats.heightBefore;
    final after = stats.heightAfter;
    final longest = before > after ? before : after;
    final kept = longest == 0
        ? 0.0
        : (before < after ? before : after) / longest;
    final reduced = AppMotion.reduceMotion(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.of(context).full),
      child: ColoredBox(
        color: colors.borderSubtle,
        child: SizedBox(
          height: AppSizes.monthlyBar,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: reduced ? 1 : 0, end: 1),
            duration: reduced ? Duration.zero : AppMotion.slow,
            curve: AppMotion.enterCurve,
            builder: (context, grow, _) => Stack(
              children: [
                _Segment(
                  share: longest == 0 ? 0 : grow,
                  color: after > before
                      ? colors.accentPrimary
                      : colors.accentPickle,
                ),
                _Segment(share: kept * grow, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const new({required this.share, required this.color});

  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: share,
    heightFactor: 1,
    alignment: AlignmentDirectional.centerStart,
    child: ColoredBox(color: color),
  );
}
