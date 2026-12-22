import 'dart:async';

import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_state.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:material_ui/material_ui.dart';

class UndoToast extends StatefulWidget {
  const new({
    required this.step,
    required this.wishPile,
    required this.mainPile,
    required this.onUndo,
    super.key,
  });

  static const undoKey = Key('explore-toast-undo');

  final SwipeStep? step;
  final Pile? wishPile;
  final Pile? mainPile;
  final VoidCallback onUndo;

  @override
  State<UndoToast> createState() => _UndoToastState();
}

class _UndoToastState extends State<UndoToast> {
  Timer? _hide;
  bool _shown = false;

  @override
  void didUpdateWidget(UndoToast old) {
    super.didUpdateWidget(old);
    final id = widget.step?.swipeId;
    if (id == old.step?.swipeId) return;
    _hide?.cancel();
    _shown = id != null;
    if (!_shown || MediaQuery.accessibleNavigationOf(context)) return;
    _hide = Timer(AppMotion.exploreToast, () {
      if (mounted) setState(() => _shown = false);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  String _message(AppLocalizations l10n, SwipeStep step) {
    final title = step.card.book.title;
    return switch (step.direction) {
      SwipeDirection.skip => l10n.exploreSkipped(title),
      SwipeDirection.want => l10n.exploreAdded(
        title,
        widget.wishPile?.label(l10n) ?? l10n.pileWishlistName,
      ),
      SwipeDirection.have => l10n.exploreAdded(
        title,
        widget.mainPile?.label(l10n) ?? l10n.pileMainName,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final l10n = context.l10n;
    return AnimatedSwitcher(
      duration: AppMotion.quick,
      child: !_shown || step == null
          ? const SizedBox.shrink()
          : GlassSurface(
              key: ValueKey(step.swipeId),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: spacing.lg,
                  end: spacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _message(l10n, step),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: typography.bodySecondary.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      key: UndoToast.undoKey,
                      onPressed: widget.onUndo,
                      child: Text(l10n.exploreUndo),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
