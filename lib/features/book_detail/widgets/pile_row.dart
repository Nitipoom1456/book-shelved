import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:book_shelved/features/piles/widgets/pile_kind_mark.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PileRow extends StatelessWidget {
  const new({super.key});

  Future<void> _choose(BuildContext context) async {
    final cubit = context.read<BookDetailCubit>();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MovePileSheet(state: cubit.state),
    );
    if (chosen != null) await cubit.moveTo(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final (pile, movable) = context.select<BookDetailCubit, (Pile?, int)>(
      (cubit) => (cubit.state.pile, cubit.state.movableTo.length),
    );
    if (pile == null || movable == 0) return const SizedBox.shrink();
    final canMove = movable > 1;
    return Center(
      child: Semantics(
        container: true,
        button: canMove,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.of(context).full),
          onTap: canMove ? () => _choose(context) : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.md,
              vertical: spacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: spacing.sm,
              children: [
                Text(
                  l10n.detailPile.toUpperCase(),
                  style: typography
                      .labelCapsFor(Localizations.localeOf(context))
                      .copyWith(color: colors.textTertiary),
                ),
                PileKindMark(kind: pile.kind),
                Flexible(
                  child: Text(
                    pile.label(l10n),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(color: colors.textPrimary),
                  ),
                ),
                if (canMove)
                  Icon(Icons.chevron_right, color: colors.textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MovePileSheet extends StatelessWidget {
  const new({required this.state});

  final BookDetailState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final radius = AppRadii.of(context).xl;
    final current = state.pile?.id;
    return GlassSurface(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.screenMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing.md,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.movePileTitle,
                  style: typography.displayTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    for (final pile in state.movableTo)
                      ListTile(
                        selected: pile.id == current,
                        leading: PileKindMark(kind: pile.kind),
                        title: Text(
                          pile.label(l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          l10n.pilesBookCount(state.pileCounts[pile.id] ?? 0),
                        ),
                        trailing: pile.id == current
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () =>
                            Navigator.of(context)
                                .pop(pile.id == current ? null : pile.id),
                      ),
                  ],
                ),
              ),
              Text(
                l10n.movePileFootnote,
                style: typography.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
