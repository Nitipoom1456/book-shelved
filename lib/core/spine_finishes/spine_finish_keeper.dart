import 'package:book_shelved/core/design_system/spine/spine_finish_scope.dart';
import 'package:book_shelved/core/spine_finishes/spine_finish_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SpineFinishKeeper extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => SpineFinishCubit(
      books: context.read(),
      piles: context.read(),
      entitlements: context.read(),
    ),
    child: BlocBuilder<SpineFinishCubit, SpineFinishState>(
      builder: (context, state) => SpineFinishScope(
        unlocked: state.unlocked,
        piles: state.piles,
        child: child,
      ),
    ),
  );
}
