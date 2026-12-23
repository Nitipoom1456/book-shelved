import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class CoverFrame extends StatelessWidget {
  const new({
    required this.size,
    required this.radius,
    required this.child,
    super.key,
  });

  final Size size;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(color: AppColors.of(context).borderCover),
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: SizedBox.fromSize(
          size: size,
          child: ExcludeSemantics(child: child),
        ),
      ),
    );
  }
}
