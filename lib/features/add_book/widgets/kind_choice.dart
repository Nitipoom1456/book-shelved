import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/piles/widgets/pile_kind_mark.dart';
import 'package:material_ui/material_ui.dart';

class KindChoice extends StatelessWidget {
  const new({required this.kind, required this.onChanged, super.key});

  static const boughtKey = Key('add-book-kind-bought');
  static const wantedKey = Key('add-book-kind-wanted');

  final PileKind kind;
  final ValueChanged<PileKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      spacing: AppSpacing.of(context).sm,
      children: [
        for (final (option, label, key) in [
          (PileKind.dong, l10n.addBookKindBought, boughtKey),
          (PileKind.wish, l10n.addBookKindWanted, wantedKey),
        ])
          Expanded(
            child: _Chip(
              key: key,
              kind: option,
              label: label,
              selected: option == kind,
              onTap: () => onChanged(option),
            ),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const new({
    required this.kind,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final PileKind kind;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final radius = BorderRadius.circular(AppRadii.of(context).md);
    final ink = selected ? colors.textPrimary : colors.textSecondary;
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
          padding: EdgeInsets.all(spacing.md),
          decoration: BoxDecoration(
            color: selected ? colors.bgSurface : Colors.transparent,
            borderRadius: radius,
            border: Border.all(
              color: selected ? colors.accentPrimary : colors.borderSubtle,
              width: selected ? AppSizes.selectedRing : AppSizes.hairline,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: spacing.sm,
            children: [
              PileKindMark(kind: kind, color: ink),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.of(context).body.copyWith(color: ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
