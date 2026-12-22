import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileAddButton extends StatelessWidget {
  const new({super.key});

  static double floorInset(BuildContext context) =>
      MediaQuery.viewPaddingOf(context).bottom +
      kFloatingActionButtonMargin +
      (kMinInteractiveDimension + AppSizes.addButtonHeight) / 2 +
      AppSpacing.of(context).lg;

  static Future<void> _add(BuildContext context) async {
    final piles = context.read<PilesCubit>();
    final current = piles.state.current;
    final result = await context.push<AddBookResult>(
      '/add',
      extra: current?.id,
    );
    if (result == null || piles.isClosed) return;
    switch (result.outcome) {
      case AddBookOutcome.added:
        piles.arrive(result.book);
      case AddBookOutcome.bought:
        piles.arrive(result.book, bought: true);
      case AddBookOutcome.goTo:
        piles.seek(result.book);
    }
  }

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
        onTap: () => _add(context),
        child: FilledButton.icon(
          onPressed: () => _add(context),
          icon: const Icon(Icons.add),
          label: Text(l10n.pileAddBook),
        ),
      ),
    );
  }
}
