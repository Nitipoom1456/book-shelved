import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String sizeSummary(BuildContext context, BookSize size) {
  final format = NumberFormat(
    '0.#',
    Localizations.localeOf(context).toLanguageTag(),
  );
  return context.l10n.sizeSummary(
    format.format(size.heightMm / 10),
    format.format(size.thicknessMm / 10),
  );
}

class SizeChips extends StatelessWidget {
  const new({required this.size, required this.onChanged, super.key});

  static Key chipKey(SizeClass sizeClass) => Key('size-${sizeClass.name}');

  final BookSize size;
  final ValueChanged<SizeClass?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      spacing: AppSpacing.of(context).sm,
      children: [
        for (final option in SizeClass.values)
          Expanded(
            child: _Chip(
              key: chipKey(option),
              label: switch (option) {
                SizeClass.pocket => l10n.sizePocket,
                SizeClass.a5 => 'A5',
                SizeClass.b5 => 'B5',
                SizeClass.large => l10n.sizeLarge,
              },
              selected: option == size.sizeClass,
              onTap: () => onChanged(
                option == size.sizeClass && size.source == SizeSource.chip
                    ? null
                    : option,
              ),
            ),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadii.of(context).md);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.quick,
          curve: AppMotion.standardCurve,
          constraints: const BoxConstraints(minHeight: AppSizes.sizeChipHeight),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.bgSurface : Colors.transparent,
            borderRadius: radius,
            border: Border.all(
              color: selected ? colors.accentPrimary : colors.borderSubtle,
              width: selected ? AppSizes.selectedRing : AppSizes.hairline,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppTypography.of(context).body.copyWith(
                color: selected ? colors.textPrimary : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
