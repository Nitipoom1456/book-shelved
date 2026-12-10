import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class BookFacts extends StatelessWidget {
  const new({required this.book, super.key});

  static const currencySymbol = '฿';

  final Book book;

  static String price(double amount, String locale) => NumberFormat.currency(
    locale: locale,
    symbol: currencySymbol,
    decimalDigits: amount == amount.roundToDouble() ? 0 : 2,
  ).format(amount);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat.yMMMd(locale);
    final facts = [
      if (book.pricePaid case final paid?)
        (l10n.detailPricePaid, price(paid, locale)),
      switch (book.purchasedAt) {
        final bought? => (l10n.detailBoughtOn, date.format(bought.toLocal())),
        null => (l10n.detailAddedOn, date.format(book.addedAt.toLocal())),
      },
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.of(context).xxl,
      children: [
        for (final (label, value) in facts) _Fact(label: label, value: value),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return MergeSemantics(
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: typography
                .labelCapsFor(Localizations.localeOf(context))
                .copyWith(color: colors.textTertiary),
          ),
          Text(
            value,
            style: typography.body.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}
