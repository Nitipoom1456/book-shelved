import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class HeightCounter extends StatelessWidget {
  const new({required this.centimeters, super.key});

  final double centimeters;

  static String label(BuildContext context, double centimeters) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return switch (PileHeight.unitFor(centimeters)) {
      HeightUnit.centimeters => l10n.pileHeightCentimeters(
        NumberFormat.decimalPattern(locale).format(centimeters.round()),
      ),
      HeightUnit.meters => l10n.pileHeightMeters(
        NumberFormat.decimalPatternDigits(
          locale: locale,
          decimalDigits: 1,
        ).format(centimeters / PileHeight.centimetersPerMeter),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.of(context).displayTitle
        .copyWith(color: AppColors.of(context).textPrimary);
    return Semantics(
      label: label(context, centimeters),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: centimeters),
        duration: AppMotion.reduceMotion(context)
            ? Duration.zero
            : AppMotion.counterRoll,
        curve: AppMotion.standardCurve,
        builder: (context, value, _) =>
            Text(label(context, value), style: style),
      ),
    );
  }
}
