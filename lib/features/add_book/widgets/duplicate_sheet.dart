import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

enum DuplicateChoice { goTo, backToPile, bought, anotherCopy }

Future<DuplicateChoice?> showDuplicateSheet(
  BuildContext context, {
  required Book book,
  required List<Pile> piles,
  bool failed = false,
}) => showModalBottomSheet<DuplicateChoice>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => DuplicateSheet(
    book: book,
    piles: piles,
    now: DateTime.now(),
    failed: failed,
  ),
);

class DuplicateSheet extends StatelessWidget {
  const new({
    required this.book,
    required this.piles,
    required this.now,
    super.key,
    this.failed = false,
  });

  static const mainKey = Key('duplicate-main');
  static const anotherCopyKey = Key('duplicate-another-copy');
  static const cancelKey = Key('duplicate-cancel');

  final Book book;
  final List<Pile> piles;
  final DateTime now;
  final bool failed;

  String _pile(AppLocalizations l10n, String id) =>
      piles.where((pile) => pile.id == id).firstOrNull?.label(l10n) ??
      l10n.pileMainName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final navigator = Navigator.of(context);
    final days = book.daysInPile(now);
    final pile = _pile(l10n, book.pileId);
    final month = DateFormat.yMMM(
      Localizations.localeOf(context).toLanguageTag(),
    ).format((book.finishedAt ?? book.addedAt).toLocal());
    final (title, places, body, action, choice) = switch (book.status) {
      BookStatus.finished => (
        l10n.duplicateFinishedTitle,
        [l10n.duplicateOnShelf(month)],
        l10n.duplicateFinishedBody(
          _pile(l10n, Pile.defaultId),
          book.timesRead + 1,
        ),
        l10n.duplicateReadAgain,
        DuplicateChoice.backToPile,
      ),
      BookStatus.dong => (
        l10n.duplicateWaitingTitle,
        [pile, l10n.pileFocusDays(days)],
        l10n.duplicateWaitingBody(days, pile),
        l10n.duplicateGoTo,
        DuplicateChoice.goTo,
      ),
      BookStatus.reading => (
        l10n.duplicateWaitingTitle,
        [l10n.duplicateOnDesk],
        l10n.duplicateReadingBody,
        l10n.duplicateGoTo,
        DuplicateChoice.goTo,
      ),
      BookStatus.wish => (
        l10n.duplicateWishTitle,
        [pile, l10n.pileFocusWanted(days)],
        l10n.duplicateWishBody(days, pile),
        l10n.duplicateBought,
        DuplicateChoice.bought,
      ),
      BookStatus.dnf => (
        l10n.duplicateRestingTitle,
        [l10n.duplicateResting(month)],
        l10n.duplicateRestingBody(pile),
        l10n.detailBackToPile,
        DuplicateChoice.backToPile,
      ),
    };
    return GlassSurface(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.of(context).xl),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.screenMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing.lg,
            children: [
              Row(
                spacing: spacing.lg,
                children: [
                  ExcludeSemantics(
                    child: CoverThumbnail(
                      seed: book.id,
                      width: AppSizes.duplicateCover,
                      coverUrl: book.coverUrl,
                      coverPath: book.coverPath,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: spacing.xs,
                      children: [
                        Semantics(
                          header: true,
                          namesRoute: true,
                          child: Text(
                            title,
                            style: typography.displayTitle.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          [book.title, ...places].join(' · '),
                          style: typography.bodySecondary.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Text(
                body,
                style: typography.body.copyWith(color: colors.textPrimary),
              ),
              if (failed)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.addBookSaveFailed,
                    style: typography.bodySecondary.copyWith(
                      color: colors.stateDanger,
                    ),
                  ),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing.sm,
                children: [
                  FilledButton(
                    key: mainKey,
                    onPressed: () => navigator.pop(choice),
                    child: Text(action),
                  ),
                  OutlinedButton(
                    key: anotherCopyKey,
                    onPressed: () => navigator.pop(DuplicateChoice.anotherCopy),
                    child: Text(l10n.duplicateAnotherCopy),
                  ),
                  TextButton(
                    key: cancelKey,
                    onPressed: navigator.pop,
                    child: Text(l10n.duplicateCancel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
