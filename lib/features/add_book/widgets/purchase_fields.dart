import 'package:book_shelved/core/design_system/platform/platform_pickers.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final _price = RegExp(r'^\d{0,7}(\.\d{0,2})?$');

class PurchaseFields extends StatelessWidget {
  const new({super.key});

  static const priceKey = Key('add-book-price');
  static const dateKey = Key('add-book-date');
  static const pileKey = Key('add-book-pile');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final cubit = context.read<AddBookCubit>();
    final purchasedAt = context.select<AddBookCubit, DateTime>(
      (c) => c.state.purchasedAt,
    );
    final (pileName, pileCount) = context.select<AddBookCubit, (String?, int)>(
      (c) => (c.state.pileName, c.state.piles.length),
    );
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.md,
      children: [
        TextFormField(
          key: priceKey,
          initialValue: _formatPrice(cubit.state.pricePaid),
          decoration: InputDecoration(
            labelText: l10n.addBookPricePaid,
            hintText: l10n.addBookOptional,
            prefixText: '฿ ',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          inputFormatters: [
            TextInputFormatter.withFunction(
              (old, next) => _price.hasMatch(next.text) ? next : old,
            ),
          ],
          onChanged: cubit.priceChanged,
        ),
        _PickerRow(
          key: dateKey,
          label: l10n.addBookPurchaseDate,
          value: DateFormat.yMMMd(locale).format(purchasedAt),
          onTap: () async {
            final today = DateUtils.dateOnly(DateTime.now());
            final picked = await showAppDatePicker(
              context,
              initialDate: purchasedAt.isAfter(today) ? today : purchasedAt,
              firstDate: DateTime(1900),
              lastDate: today,
            );
            if (picked != null) cubit.purchaseDateChanged(picked);
          },
        ),
        _PickerRow(
          key: pileKey,
          label: l10n.addBookPile,
          value: pileName ?? '',
          onTap: pileCount < 2
              ? null
              : () async {
                  final piles = cubit.state.piles;
                  final picked = await showAppActionSheet<String>(
                    context,
                    title: l10n.addBookPile,
                    actions: [
                      for (final pile in piles)
                        AppSheetAction(label: pile.name, value: pile.id),
                    ],
                  );
                  if (picked != null) cubit.pileChanged(picked);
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
