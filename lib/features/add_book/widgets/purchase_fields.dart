import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/platform/platform_pickers.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:book_shelved/features/add_book/widgets/kind_choice.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final _price = RegExp(r'^\d{0,7}(\.\d{0,2})?$');

class AddBookPurchase extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final cubit = context.read<AddBookCubit>();
    final (kind, purchasedAt, pile, piles) = context
        .select<AddBookCubit, (PileKind, DateTime, Pile?, List<Pile>)>(
          (c) =>
              (c.state.kind, c.state.purchasedAt, c.state.pile, c.state.piles),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.md,
      children: [
        KindChoice(kind: kind, onChanged: cubit.kindChanged),
        PurchaseFields(
          bought: kind == PileKind.dong,
          price: cubit.state.pricePaid,
          onPriceChanged: cubit.priceChanged,
          purchasedAt: purchasedAt,
          onDateChanged: cubit.purchaseDateChanged,
          pile: pile,
          piles: piles,
          onPileChanged: cubit.pileChanged,
        ),
      ],
    );
  }
}

class PurchaseFields extends StatelessWidget {
  const new({
    required this.price,
    required this.onPriceChanged,
    required this.purchasedAt,
    required this.onDateChanged,
    required this.pile,
    required this.piles,
    required this.onPileChanged,
    this.bought = true,
    super.key,
  });

  static const priceKey = Key('add-book-price');
  static const dateKey = Key('add-book-date');
  static const pileKey = Key('add-book-pile');

  final double? price;
  final ValueChanged<String> onPriceChanged;
  final DateTime purchasedAt;
  final ValueChanged<DateTime> onDateChanged;
  final Pile? pile;
  final List<Pile> piles;
  final ValueChanged<String> onPileChanged;
  final bool bought;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.md,
      children: [
        AnimatedSize(
          duration: AppMotion.reduceMotion(context)
              ? Duration.zero
              : AppMotion.quick,
          curve: AppMotion.standardCurve,
          alignment: Alignment.topCenter,
          child: !bought
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: spacing.md,
                  children: [
                    TextFormField(
                      key: priceKey,
                      initialValue: _formatPrice(price),
                      decoration: InputDecoration(
                        labelText: l10n.addBookPricePaid,
                        hintText: l10n.addBookOptional,
                        prefixText: '฿ ',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        TextInputFormatter.withFunction(
                          (old, next) =>
                              _price.hasMatch(next.text) ? next : old,
                        ),
                      ],
                      onChanged: onPriceChanged,
                    ),
                    _PickerRow(
                      key: dateKey,
                      label: l10n.addBookPurchaseDate,
                      value: DateFormat.yMMMd(locale).format(purchasedAt),
                      onTap: () async {
                        final today = DateUtils.dateOnly(DateTime.now());
                        final picked = await showAppDatePicker(
                          context,
                          initialDate: purchasedAt.isAfter(today)
                              ? today
                              : purchasedAt,
                          firstDate: DateTime(1900),
                          lastDate: today,
                        );
                        if (picked != null) onDateChanged(picked);
                      },
                    ),
                  ],
                ),
        ),
        _PickerRow(
          key: pileKey,
          label: l10n.addBookPile,
          value: pile?.label(l10n) ?? '',
          onTap: piles.length < 2
              ? null
              : () async {
                  final picked = await showAppActionSheet<String>(
                    context,
                    title: l10n.addBookPile,
                    actions: [
                      for (final pile in piles)
                        AppSheetAction(label: pile.label(l10n), value: pile.id),
                    ],
                  );
                  if (picked != null) onPileChanged(picked);
                },
        ),
      ],
    );
  }

  static String _formatPrice(double? price) {
    if (price == null) return '';
    return price == price.roundToDouble()
        ? price.toStringAsFixed(0)
        : price.toString();
  }
}

class _PickerRow extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final radius = BorderRadius.circular(AppRadii.of(context).md);
    return Material(
      color: colors.bgSurface,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.lg,
            vertical: spacing.md,
          ),
          child: Row(
            spacing: spacing.md,
            children: [
              Text(
                label,
                style: type.bodySecondary.copyWith(color: colors.textSecondary),
              ),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: type.body.copyWith(color: colors.textPrimary),
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right, color: colors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
