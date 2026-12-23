import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/themes/theme_tile.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/spine_finishes/spine_finish_cubit.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:book_shelved/features/spine_finish/spine_finish_label.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _pileSample = 3;

Future<void> showBookFinishSheet(
  BuildContext context,
  Book book, {
  double age = 0,
}) {
  final cubit = context.read<SpineFinishCubit>();
  return _show(
    context,
    SpineFinishSheet(
      title: context.l10n.finishTitle,
      books: [book],
      age: age,
      chosen: book.spineFinish,
      pileFinish: cubit.state.piles[book.pileId] ?? SpineFinish.plain,
      followsPile: true,
      onSave: (finish) => cubit.giveBook(book.id, finish),
    ),
  );
}

Future<void> showPileFinishSheet(BuildContext context, Pile pile) async {
  final cubit = context.read<SpineFinishCubit>();
  final books = await context.read<BookRepository>().watchPile(pile.id).first;
  if (!context.mounted) return;
  final drawn = books.where((book) => book.spinePhoto == null);
  await _show(
    context,
    SpineFinishSheet(
      title: context.l10n.finishPileTitle(pile.label(context.l10n)),
      note: context.l10n.finishPileNote,
      books: drawn.isEmpty
          ? [_sampleOf(pile)]
          : drawn.take(_pileSample).toList(),
      chosen: pile.spineFinish ?? SpineFinish.plain,
      onSave: (finish) => cubit.givePile(pile.id, finish),
    ),
  );
}

Book _sampleOf(Pile pile) => Book(
  id: pile.id,
  title: '',
  authors: const [],
  status: BookStatus.dong,
  pileId: pile.id,
  addedAt: pile.createdAt,
);

Future<void> _show(BuildContext context, SpineFinishSheet sheet) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );

class SpineFinishSheet extends StatefulWidget {
  const new({
    required this.title,
    required this.books,
    required this.chosen,
    required this.onSave,
    this.note,
    this.age = 0,
    this.pileFinish = SpineFinish.plain,
    this.followsPile = false,
    super.key,
  });

  final String title;
  final String? note;
  final List<Book> books;
  final double age;
  final SpineFinish? chosen;
  final SpineFinish pileFinish;
  final bool followsPile;
  final Future<SpineFinishOutcome> Function(SpineFinish? finish) onSave;

  @override
  State<SpineFinishSheet> createState() => _SpineFinishSheetState();
}

class _SpineFinishSheetState extends State<SpineFinishSheet> {
  late SpineFinish? _picked = widget.chosen;
  bool _busy = false;
  bool _failed = false;

  SpineFinish get _shown => _picked ?? widget.pileFinish;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final outcome = await widget.onSave(_picked);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = outcome == SpineFinishOutcome.failed;
    });
    if (outcome == SpineFinishOutcome.saved) Navigator.of(context).pop();
    if (outcome != SpineFinishOutcome.needsLifetime) return;
    final finishes = context.read<SpineFinishCubit>();
    await context.push<void>('/paywall');
    finishes.forgetWanted();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final entitlements = context.read<EntitlementService>();
    final secondary = typography.bodySecondary.copyWith(
      color: colors.textSecondary,
    );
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
              Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: typography.displayTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (widget.note case final note?) Text(note, style: secondary),
              _Preview(books: widget.books, age: widget.age, finish: _shown),
              _Tiles(
                book: widget.books.first,
                pileFinish: widget.followsPile ? widget.pileFinish : null,
                picked: _picked,
                onPicked: (finish) => setState(() => _picked = finish),
              ),
              if (_failed)
                Semantics(
                  liveRegion: true,
                  child: Text(l10n.detailSaveFailed, style: secondary),
                ),
              StreamBuilder(
                stream: entitlements.watch(),
                builder: (context, _) => FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(
                    entitlements.canUsePremiumSpines
                        ? l10n.finishSave
                        : l10n.finishSaveLocked,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const new({required this.books, required this.age, required this.finish});

  final List<Book> books;
  final double age;
  final SpineFinish finish;

  @override
  Widget build(BuildContext context) {
    final spines = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final book in books)
          BookSpine(book: book, age: age, finish: finish),
      ],
    );
    return ExcludeSemantics(
      child: HeroMode(
        enabled: false,
        child: SizedBox(
          height: AppSizes.finishPreviewHeight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AppMotion.reduceMotion(context)
                ? spines
                : TweenAnimationBuilder(
                    key: ValueKey(finish),
                    tween: Tween<double>(
                      begin: AppMotion.finishTiltDegrees * math.pi / 180,
                      end: 0,
                    ),
                    duration: AppMotion.slow,
                    curve: AppMotion.enterCurve,
                    builder: (context, angle, child) =>
                        Transform.rotate(angle: angle, child: child),
                    child: spines,
                  ),
          ),
        ),
      ),
    );
  }
}

class _Tiles extends StatelessWidget {
  const new({
    required this.book,
    required this.pileFinish,
    required this.picked,
    required this.onPicked,
  });

  static const _columns = 3;

  final Book book;
  final SpineFinish? pileFinish;
  final SpineFinish? picked;
  final ValueChanged<SpineFinish?> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final width = ((box.maxWidth - spacing.md * (_columns - 1)) / _columns)
            .floorToDouble();
        return Wrap(
          spacing: spacing.md,
          runSpacing: spacing.md,
          children: [
            for (final (finish, drawn, label) in [
              if (pileFinish case final pile?) (null, pile, l10n.finishAsPile),
              for (final finish in SpineFinish.values)
                (finish, finish, finish.label(l10n)),
            ])
              ThemeTile(
                label: label,
                selected: picked == finish,
                size: Size(width, AppSizes.finishTileHeight),
                onTap: () => onPicked(finish),
                child: ColoredBox(
                  color: colors.bgCanvas,
                  child: Center(
                    child: CustomPaint(
                      size: Size(
                        width - spacing.md * 2,
                        AppSizes.finishTileSpine,
                      ),
                      painter: BookSpine.painterFor(
                        context,
                        book,
                        ghost: 0,
                        finish: drawn,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
