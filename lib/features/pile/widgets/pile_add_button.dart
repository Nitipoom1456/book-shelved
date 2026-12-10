import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileAddButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        shadows: AppElevation.of(context).mid,
      ),
      child: FilledButton.icon(
        onPressed: () => context.push('/add'),
        icon: const Icon(Icons.add),
        label: Text(context.l10n.pileAddBook),
      ),
    );
  }
}
