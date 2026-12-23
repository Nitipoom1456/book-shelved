import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/widgets/height_counter.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/pile_tabs.dart';
import 'package:book_shelved/features/shelf/shelf_cubit.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileTopBar extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final year = context.read<WrappedSeason>().openYear;
    return Row(
      spacing: AppSpacing.of(context).sm,
      children: [
        const Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: PileTabs(),
          ),
        ),
        if (year != null) _WrappedButton(year: year),
        const _SettingsButton(),
      ],
    );
  }
}

class PileCounter extends StatelessWidget {
  const new({required this.kind, super.key});

  const new placeholder({super.key}) : kind = null;

  final PileKind? kind;

  @override
  Widget build(BuildContext context) {
    final kind = this.kind;
    if (kind == null) {
      final typography = AppTypography.of(context);
      return ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('', style: typography.displayTitle),
            Text('', style: typography.bodySecondary),
          ],
        ),
      );
    }
    final l10n = context.l10n;
    final (status, count, height) = context
        .select<PileCubit, (PileStatus, int, double)>(
          (cubit) => (
            cubit.state.status,
            cubit.state.pile.length,
            cubit.state.heightCentimeters,
          ),
        );
    final finished = kind == PileKind.dong
        ? context.select<ShelfCubit, int>((cubit) => cubit.state.finishedCount)
        : 0;
    return Visibility.maintain(
      visible: status == PileStatus.ready,
      child: _CounterLines(
        centimeters: height,
        count: switch (kind) {
          PileKind.dong => l10n.pileBookCount(count),
          PileKind.wish => l10n.pileWishCount(count),
        },
        finished: finished,
        inset: kind == PileKind.dong
            ? AppSizes.glassIconButton + AppSpacing.of(context).sm
            : 0,
      ),
    );
  }
}

class _CounterLines extends StatelessWidget {
  const new({
    required this.centimeters,
    required this.count,
    this.finished = 0,
    this.inset = 0,
  });

  final double centimeters;
  final String count;
  final int finished;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final title = typography.displayTitle;
    final secondary = typography.bodySecondary.copyWith(
      color: colors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          height:
              (MediaQuery.textScalerOf(context).scale(title.fontSize!) *
                      title.height!)
                  .roundToDouble(),
          padding: EdgeInsetsDirectional.only(end: inset),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              container: true,
              child: HeightCounter(centimeters: centimeters),
            ),
          ),
        ),
        Wrap(
          children: [
            Semantics(
              container: true,
              child: Text(
                finished > 0 ? '$count · ' : count,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: secondary,
              ),
            ),
            if (finished > 0)
              Semantics(
                container: true,
                button: true,
                hint: context.l10n.shelfOpen,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.read<PilesCubit>().showShelf(),
                  child: Text(
                    '${context.l10n.shelfFinishedCount(finished)} ›',
                    style: secondary.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.of(context).full),
      child: SizedBox.square(
        dimension: AppSizes.glassIconButton,
        child: IconButton(
          tooltip: context.l10n.pileSettings,
          onPressed: () => context.push('/settings'),
          icon: const Icon(Icons.settings_outlined),
        ),
      ),
    );
  }
}

class _WrappedButton extends StatelessWidget {
  const new({required this.year});

  final int year;

  @override
  Widget build(BuildContext context) {
    final full = BorderRadius.circular(AppRadii.of(context).full);
    return GlassSurface(
      borderRadius: full,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: full,
          onTap: () => context.push('/wrapped/$year'),
          child: Semantics(
            button: true,
            child: SizedBox(
              height: AppSizes.glassIconButton,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.of(context).md,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    context.l10n.wrappedPill('$year'),
                    style: AppTypography.of(context).labelMedium
                        .copyWith(color: AppColors.of(context).textPrimary),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
