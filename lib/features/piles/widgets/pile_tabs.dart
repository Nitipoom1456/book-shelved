import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/new_pile_sheet.dart';
import 'package:book_shelved/features/piles/widgets/pile_dialogs.dart';
import 'package:book_shelved/features/piles/widgets/pile_kind_mark.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PileTabs extends StatefulWidget {
  const new({required this.pages, super.key});

  final PageController pages;

  @override
  State<PileTabs> createState() => _PileTabsState();
}

class _PileTabsState extends State<PileTabs> {
  final _tabKeys = <String, GlobalKey>{};
  Drag? _swipe;
  String? _shown;

  void _keepInView(String? pileId) {
    if (pileId == null || pileId == _shown) return;
    _shown = pileId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tab = _tabKeys[pileId]?.currentContext;
      if (tab == null || !tab.mounted) return;
      Scrollable.ensureVisible(
        tab,
        alignment: 0.5,
        duration: AppMotion.reduceMotion(tab)
            ? Duration.zero
            : AppMotion.standard,
        curve: AppMotion.standardCurve,
      ).ignore();
    });
  }

  void _start(DragStartDetails details) {
    if (!widget.pages.hasClients) return;
    _swipe = widget.pages.position.drag(details, () => _swipe = null);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PilesCubit>().state;
    final current = state.current;
    _keepInView(current?.id);
    final radius = BorderRadius.circular(AppRadii.of(context).full);
    final spacing = AppSpacing.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _start,
      onHorizontalDragUpdate: (details) => _swipe?.update(details),
      onHorizontalDragEnd: (details) => _swipe?.end(details),
      onHorizontalDragCancel: () => _swipe?.cancel(),
      child: Semantics(
        container: true,
        label: context.l10n.pilesTabs,
        child: GlassSurface(
          borderRadius: radius,
          child: Padding(
            padding: EdgeInsets.all(spacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    child: Row(
                      children: [
                        for (final pile in state.piles)
                          _Tab(
                            key: _tabKeys[pile.id] ??= GlobalKey(),
                            pile: pile,
                            selected: pile.id == current?.id,
                          ),
                      ],
                    ),
                  ),
                ),
                const _NewPileButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const new({required this.pile, required this.selected, super.key});

  final Pile pile;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final ink = selected ? colors.textPrimary : colors.textSecondary;
    final label = pile.label(l10n);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSizes.pileTabMaxWidth),
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label, ${pile.kindLabel(l10n)}',
        onLongPressHint: l10n.pilesManage,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.read<PilesCubit>().select(pile.id),
          onLongPress: () => showPileMenu(context, pile),
          child: AnimatedContainer(
            duration: AppMotion.quick,
            curve: AppMotion.standardCurve,
            constraints: BoxConstraints(
              minHeight: AppSizes.glassIconButton - spacing.xs * 2,
            ),
            padding: EdgeInsets.symmetric(horizontal: spacing.md),
            decoration: BoxDecoration(
              color: selected ? colors.bgSurface : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.of(context).full),
              boxShadow: selected ? AppElevation.of(context).low : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: spacing.xs,
              children: [
                PileKindMark(kind: pile.kind, color: ink),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.labelMedium.copyWith(color: ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewPileButton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.pilesNewPile,
      visualDensity: VisualDensity.compact,
      onPressed: () =>
          NewPileSheet.show(context, context.read<PilesCubit>()).ignore(),
      icon: const Icon(Icons.add),
    );
  }
}
