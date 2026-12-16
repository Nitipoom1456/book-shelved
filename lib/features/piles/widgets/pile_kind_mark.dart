import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

class PileKindMark extends StatelessWidget {
  const new({required this.kind, this.color, super.key});

  final PileKind kind;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? AppColors.of(context).textSecondary;
    return SizedBox.square(
      dimension: AppSizes.pileKindMark,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: kind == PileKind.dong ? ink : null,
          border: kind == PileKind.wish ? Border.all(color: ink) : null,
        ),
      ),
    );
  }
}
