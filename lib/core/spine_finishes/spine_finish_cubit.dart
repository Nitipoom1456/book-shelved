import 'dart:async';

import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SpineFinishOutcome { saved, needsLifetime, failed }

class SpineFinishState extends Equatable {
  const new({required this.unlocked, this.piles = const {}});

  final bool unlocked;
  final Map<String, SpineFinish> piles;

  @override
  List<Object?> get props => [unlocked, piles];
}

class SpineFinishCubit extends Cubit<SpineFinishState> {
  new({required this._books, required this._piles, required this._entitlements})
    : super(SpineFinishState(unlocked: _entitlements.canUsePremiumSpines)) {
    _subscriptions = [
      _piles.watchPiles().listen(_pilesChanged, onError: (Object _) {}),
      _entitlements.watch().skip(1).listen((_) => _entitlementChanged()),
    ];
  }

  final BookRepository _books;
  final PileRepository _piles;
  final EntitlementService _entitlements;
  Future<void> Function()? _wanted;
  late final List<StreamSubscription<Object?>> _subscriptions;

  Future<SpineFinishOutcome> giveBook(String bookId, SpineFinish? finish) =>
      _save(() => _books.setSpineFinish(bookId, finish));

  Future<SpineFinishOutcome> givePile(String pileId, SpineFinish? finish) =>
      _save(() => _piles.setSpineFinish(pileId, finish));

  void forgetWanted() {
    if (!_entitlements.canUsePremiumSpines) _wanted = null;
  }

  Future<SpineFinishOutcome> _save(Future<void> Function() write) async {
    if (!_entitlements.canUsePremiumSpines) {
      _wanted = write;
      return SpineFinishOutcome.needsLifetime;
    }
    _wanted = null;
    try {
      await write();
      return SpineFinishOutcome.saved;
    } on Object {
      return SpineFinishOutcome.failed;
    }
  }

  void _pilesChanged(List<Pile> piles) => emit(
    SpineFinishState(
      unlocked: state.unlocked,
      piles: {for (final Pile(:id, :spineFinish) in piles) id: ?spineFinish},
    ),
  );

  void _entitlementChanged() {
    final unlocked = _entitlements.canUsePremiumSpines;
    emit(SpineFinishState(unlocked: unlocked, piles: state.piles));
    if (_wanted case final wanted? when unlocked) _save(wanted).ignore();
  }

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    await super.close();
  }
}
