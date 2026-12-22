import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:book_shelved/features/book_detail/widgets/bought_sheet.dart';
import 'package:book_shelved/features/book_detail/widgets/rise_in.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class DetailActions extends StatefulWidget {
  const new({required this.book, this.struck = false, super.key});

  final Book book;
  final bool struck;

  @override
  State<DetailActions> createState() => _DetailActionsState();
}

class _DetailActionsState extends State<DetailActions>
    with SingleTickerProviderStateMixin {
  static final Duration _leaveDuration =
      AppMotion.gongButtonsDelay + AppMotion.gongButtonsFade;

  late final _leave = AnimationController(
    vsync: this,
    duration: _leaveDuration,
  );
  late final _leaveOpacity = ReverseAnimation(
    CurvedAnimation(
      parent: _leave,
      curve: Interval(
        AppMotion.gongButtonsDelay.inMicroseconds /
            _leaveDuration.inMicroseconds,
        1,
        curve: AppMotion.exitCurve,
      ),
    ),
  );
  Book? _leaving;

  @override
  void didUpdateWidget(DetailActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.struck &&
        !oldWidget.struck &&
        oldWidget.book.status == BookStatus.reading &&
        !AppMotion.reduceMotion(context)) {
      _leaving = oldWidget.book;
      unawaited(
        _leave.forward(from: 0).whenComplete(() {
          if (mounted) setState(() => _leaving = null);
        }),
      );
    }
  }

  @override
  void dispose() {
    _leave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (busy, deskFull, canBuy) = context
        .select<BookDetailCubit, (bool, bool, bool)>(
          (c) => (c.state.busy, c.state.deskFull, c.state.dongPiles.isNotEmpty),
        );
    final leaving = _leaving;
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        RiseIn(
          enabled: widget.struck,
          delay: AppMotion.gongChipDelay,
          child: _Actions(
            book: widget.book,
            busy: busy,
            deskFull: deskFull,
            canBuy: canBuy,
          ),
        ),
        if (leaving != null)
          IgnorePointer(
            child: FadeTransition(
              opacity: _leaveOpacity,
              child: _Actions(
                book: leaving,
                busy: true,
                deskFull: deskFull,
                canBuy: canBuy,
              ),
            ),
          ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const new({
    required this.book,
    required this.busy,
    required this.deskFull,
    required this.canBuy,
  });

  final Book book;
  final bool busy;
  final bool deskFull;
  final bool canBuy;

  static Future<void> _buy(BuildContext context) async {
    final cubit = context.read<BookDetailCubit>();
    final navigator = Navigator.of(context);
    final purchase = await showBoughtSheet(
      context,
      piles: cubit.state.dongPiles,
      today: cubit.state.asOf,
    );
    if (purchase == null) return;
    final bought = await cubit.markBought(
      price: purchase.price,
      purchasedAt: purchase.purchasedAt,
      pileId: purchase.pileId,
    );
    if (bought != null && navigator.mounted) navigator.pop(bought);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<BookDetailCubit>();
    final spacing = AppSpacing.of(context);
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    String on(DateTime? moment) =>
        date.format((moment ?? book.addedAt).toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.sm,
      children: switch (book.status) {
        BookStatus.wish => [
          FilledButton(
            onPressed: busy || !canBuy ? null : () => _buy(context),
            child: Text(l10n.detailBoughtIt),
          ),
        ],
        BookStatus.dong => [
          FilledButton(
            onPressed: busy || deskFull ? null : cubit.startReading,
            child: Text(l10n.detailStartReading),
          ),
          if (deskFull) _Note(l10n.detailDeskFull(deskCapacity)),
        ],
        BookStatus.reading => [
          _Note(l10n.detailReadingSince(on(book.startedAt))),
          FilledButton(
            onPressed: busy ? null : cubit.finish,
            child: Text(l10n.detailFinish),
          ),
          TextButton(
            onPressed: busy ? null : cubit.giveUp,
            child: Text(l10n.detailGiveUp),
          ),
        ],
        BookStatus.finished => [
          _Note(l10n.detailFinishedOn(on(book.finishedAt))),
        ],
        BookStatus.dnf => [
          _Note(l10n.detailGaveUpOn(on(book.finishedAt))),
          FilledButton(
            onPressed: busy || deskFull ? null : cubit.keepReading,
            child: Text(l10n.detailKeepReading),
          ),
          if (deskFull) _Note(l10n.detailDeskFull(deskCapacity)),
          OutlinedButton(
            onPressed: busy ? null : cubit.backToPile,
            child: Text(l10n.detailBackToPile),
          ),
        ],
      },
    );
  }
}

class _Note extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: AppTypography.of(context).bodySecondary
          .copyWith(color: AppColors.of(context).textSecondary),
    );
  }
}
