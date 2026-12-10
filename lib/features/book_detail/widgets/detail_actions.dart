import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class DetailActions extends StatelessWidget {
  const new({required this.book, super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<BookDetailCubit>();
    final (busy, deskFull) = context.select<BookDetailCubit, (bool, bool)>(
      (c) => (c.state.busy, c.state.deskFull),
    );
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
        BookStatus.wish => const [],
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
        BookStatus.dnf => [_Note(l10n.detailGaveUpOn(on(book.finishedAt)))],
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
