import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ExploreVisit {
  new(this.pileId);

  final String pileId;
  AddBookResult? result;
}

Future<void> openExplore(BuildContext context, String pileId) async {
  final piles = context.read<PilesCubit>();
  final visit = ExploreVisit(pileId);
  await context.push<void>('/explore', extra: visit);
  if (visit.result case final result? when !piles.isClosed) {
    piles.receive(result);
  }
}
