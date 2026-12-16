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
import 'package:book_shelved/features/piles/widgets/pile_tabs.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileTopBar extends StatelessWidget {
  const new({required this.pages, super.key});

  final PageController pages;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.of(context).sm,
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: PileTabs(pages: pages),
          ),
        ),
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
    return Visibility.maintain(
      visible: status == PileStatus.ready,
      child: _CounterLines(
        centimeters: height,
        count: switch (kind) {
          PileKind.dong => l10n.pileBookCount(count),
          PileKind.wish => l10n.pileWishCount(count),
        },
      ),
    );
  }
}

class _CounterLines extends StatelessWidget {
  const new({required this.centimeters, required this.count});

  final double centimeters;
  final String count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          child: HeightCounter(centimeters: centimeters),
        ),
        Semantics(
          container: true,
          child: Text(
            count,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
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
