import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class DaysInPile extends StatelessWidget {
  const new({required this.book, super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final days = context.select<BookDetailCubit, int>(
      (c) => c.state.daysInPile,
    );
    final wanted = book.status == BookStatus.wish;
    final inPile = book.status == BookStatus.dong;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Semantics(
      container: true,
      label: wanted
          ? l10n.detailDaysWantedLabel(days)
          : inPile
          ? l10n.detailDaysInPileLabel(days)
          : l10n.detailDaysWaitedLabel(days),
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            NumberFormat.decimalPattern(locale).format(days),
            style: typography.heroNumber.copyWith(color: colors.textPrimary),
          ),
          Text(
            wanted
                ? l10n.detailDaysWanted(days)
                : inPile
                ? l10n.detailDaysInPile(days)
                : l10n.detailDaysWaited(days),
            style: typography.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
