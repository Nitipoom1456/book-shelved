import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:book_shelved/features/book_detail/widgets/book_facts.dart';
import 'package:book_shelved/features/book_detail/widgets/cover_hero.dart';
import 'package:book_shelved/features/book_detail/widgets/days_in_pile.dart';
import 'package:book_shelved/features/book_detail/widgets/detail_actions.dart';
import 'package:book_shelved/features/book_detail/widgets/finish_sheet.dart';
import 'package:book_shelved/features/book_detail/widgets/gong_cover.dart';
import 'package:book_shelved/features/book_detail/widgets/pile_row.dart';
import 'package:book_shelved/features/book_detail/widgets/review_section.dart';
import 'package:book_shelved/features/book_detail/widgets/size_card.dart';
import 'package:book_shelved/features/book_detail/widgets/staggered_entrance.dart';
import 'package:book_shelved/features/buy_online/store_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class BookDetailPage extends StatelessWidget {
  const new({required this.bookId, this.initial, super.key});

  final String bookId;
  final Book? initial;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => BookDetailCubit(
        books: context.read(),
        piles: context.read(),
        bookId: bookId,
        initial: initial,
      ),
      child: const _BookDetailView(),
    );
  }
}

class _BookDetailView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final book = context.select<BookDetailCubit, Book?>((c) => c.state.book);
    final status = context.select<BookDetailCubit, BookDetailStatus>(
      (c) => c.state.status,
    );
    return BlocListener<BookDetailCubit, BookDetailState>(
      listenWhen: (previous, current) =>
          current.problem != null && previous.problem != current.problem,
      listener: (context, state) {
        final message = switch (state.problem!) {
          BookDetailProblem.deskFull => l10n.detailDeskFull(deskCapacity),
          BookDetailProblem.saveFailed => l10n.detailSaveFailed,
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        context.read<BookDetailCubit>().problemShown();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GlassSurface(
              tint: book == null ? null : SpineColors.of(book),
              borderRadius: BorderRadius.zero,
              edge: false,
              child: const SizedBox.expand(),
            ),
            SafeArea(
              child: switch ((status, book)) {
                (BookDetailStatus.ready, final book?) => _Detail(book: book),
                (BookDetailStatus.notFound, _) => _Message(l10n.detailNotFound),
                (BookDetailStatus.failure, _) => _Message(
                  l10n.detailLoadFailed,
                ),
                _ => const _TopBar(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatefulWidget {
  const new({required this.book});

  final Book book;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  bool _struck = false;
  Timer? _sheet;

  @override
  void didUpdateWidget(_Detail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_struck &&
        oldWidget.book.status == BookStatus.reading &&
        widget.book.status == BookStatus.finished) {
      _struck = true;
      Haptics.of(context).heavy().ignore();
      context.read<Gong>().ring().ignore();
      _sheet = Timer(AppMotion.finishSheetDelay, () => _review().ignore());
    }
  }

  Future<void> _review() async {
    final cubit = context.read<BookDetailCubit>();
    final navigator = Navigator.of(context);
    final review = await showFinishSheet(
      context,
      rating: widget.book.rating,
      notes: widget.book.notes ?? '',
    );
    if (review != null) {
      await cubit.review(rating: review.rating, notes: review.notes);
    }
    final book = cubit.state.book;
    if (book != null && navigator.mounted && navigator.canPop()) {
      navigator.pop(book);
    }
  }

  @override
  void dispose() {
    _sheet?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final byline = [
      if (book.authors.isNotEmpty) book.authors.join(', '),
      if (book.pageCount case final pages?) l10n.addBookPages(pages),
      if (book.pastReads.isNotEmpty) l10n.detailTimesRead(book.timesRead),
    ].join(' · ');
    return ListView(
      padding: EdgeInsets.fromLTRB(spacing.xl, 0, spacing.xl, spacing.xxxl),
      children: [
        _TopBar(book: book),
        Center(
          child: GongCover(
            struck: _struck,
            child: CoverHero(book: book),
          ),
        ),
        SizedBox(height: spacing.xl),
        StaggeredEntrance(
          spacing: spacing.xl,
          children: [
            Column(
              spacing: spacing.xs,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    book.title,
                    textAlign: TextAlign.center,
                    style: typography.displayTitle.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                if (byline.isNotEmpty)
                  Text(
                    byline,
                    textAlign: TextAlign.center,
                    style: typography.bodySecondary.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
            DaysInPile(book: book),
            BookFacts(book: book),
            const PileRow(),
            DetailActions(book: book, struck: _struck),
            if (book.status == BookStatus.wish && sellsOnline(context))
              BuyOnlineSection(book: book),
            if (book.status == BookStatus.finished)
              ReviewSection(book: book, rise: _struck),
            SizeCard(book: book),
          ],
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const new({this.book});

  final Book? book;

  @override
  Widget build(BuildContext context) {
    final book = this.book;
    return Row(
      children: [
        const BackButton(),
        const Spacer(),
        if (book != null &&
            book.status != BookStatus.wish &&
            sellsOnline(context))
          PopupMenuButton<_More>(
            icon: const Icon(Icons.more_horiz),
            onSelected: (_) => showBuyOnlineSheet(context, book),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _More.buyAgain,
                child: Text(context.l10n.buyOnlineAgain),
              ),
            ],
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      children: [
        const _TopBar(),
        Expanded(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.of(context).xl),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: AppTypography.of(context).body
                    .copyWith(color: colors.textSecondary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

enum _More { buyAgain }
