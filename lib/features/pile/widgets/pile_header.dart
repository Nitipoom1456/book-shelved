import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/widgets/height_counter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileHeader extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final locale = Localizations.localeOf(context);
    final (status, count, height) = context
        .select<PileCubit, (PileStatus, int, double)>(
          (cubit) => (
            cubit.state.status,
            cubit.state.pile.length,
            cubit.state.heightCentimeters,
          ),
        );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.pileTitle.toUpperCase(),
            style: typography
                .labelCapsFor(locale)
                .copyWith(color: colors.textSecondary),
          ),
        ),
        SizedBox(height: AppSpacing.of(context).xs),
        if (status == PileStatus.ready) ...[
          HeightCounter(centimeters: height),
          Text(
            l10n.pileBookCount(count),
            style: typography.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: details),
        const _SettingsButton(),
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
