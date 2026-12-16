import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class FocusLabel extends StatelessWidget {
  const new({
    required this.focus,
    required this.daysOf,
    super.key,
    this.lifted,
  });

  final ValueListenable<Book?> focus;
  final int Function(Book book) daysOf;
  final ValueListenable<String?>? lifted;

  static ValueKey<String> keyOf(Book book) =>
      ValueKey('focus-label/${book.id}');

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final lifted = this.lifted ?? const _NothingLifted();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(
              right: AppSpacing.of(context).screenMargin,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.focusLabelMaxWidth,
              ),
              child: ListenableBuilder(
                listenable: Listenable.merge([focus, lifted]),
                builder: (context, _) {
                  final book = lifted.value == null ? focus.value : null;
                  return AnimatedSwitcher(
                    duration: reduceMotion
                        ? AppMotion.focusLabelReduced
                        : AppMotion.focusLabelIn,
                    reverseDuration: reduceMotion
                        ? AppMotion.focusLabelReduced
                        : AppMotion.focusLabelOut,
                    switchInCurve: AppMotion.enterCurve,
                    switchOutCurve: AppMotion.exitCurve,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerRight,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) => _transition(
                      child,
                      animation,
                      incoming: book != null && child.key == keyOf(book),
                      slide: !reduceMotion,
                    ),
                    child: switch (book) {
                      final book? => _Label(
                        key: keyOf(book),
                        book: book,
                        days: daysOf(book),
                      ),
                      null => const SizedBox.shrink(),
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _transition(
    Widget child,
    Animation<double> animation, {
    required bool incoming,
    required bool slide,
  }) {
    final faded = FadeTransition(opacity: animation, child: child);
    if (!incoming || !slide) return faded;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform.translate(
        offset: Offset((1 - animation.value) * AppMotion.focusLabelShift, 0),
        child: child,
      ),
      child: faded,
    );
  }
}

class _NothingLifted extends ValueListenable<String?> {
  const new();

  @override
  String? get value => null;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

class _Label extends StatelessWidget {
  const new({required this.book, required this.days, super.key});

  final Book book;
  final int days;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final details = [
      if (book.status == BookStatus.wish)
        context.l10n.pileFocusWanted(days)
      else
        context.l10n.pileFocusDays(days),
      if (book.authors.isNotEmpty) book.authors.join(', '),
    ].join(' · ');
    return GlassSurface(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: typography.bookTitle.copyWith(color: colors.textPrimary),
            ),
            Text(
              details,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.bodySecondary.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
