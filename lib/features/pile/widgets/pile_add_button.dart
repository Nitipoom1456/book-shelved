import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileAddButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        shadows: AppElevation.of(context).mid,
      ),
      child: Semantics(
        label: l10n.pileAddBookLabel,
        button: true,
        excludeSemantics: true,
        onTap: () => context.push('/add'),
        child: FilledButton.icon(
          onPressed: () => context.push('/add'),
          icon: const Icon(Icons.add),
          label: Text(l10n.pileAddBook),
        ),
      ),
    );
  }
}
