import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/piles/piles_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:book_shelved/features/piles/piles_state.dart';

class PilesCubit extends Cubit<PilesState> {
  new({required this._piles, required this._entitlements})
    : super(const PilesState()) {
    _subscriptions = [
      _piles.watchPiles().listen(_pilesChanged, onError: _failed),
      _piles.watchStackCounts().listen(
        (counts) => emit(state.copyWith(counts: counts)),
        onError: _failed,
      ),
    ];
  }

  final PileRepository _piles;
  final EntitlementService _entitlements;
  late final List<StreamSubscription<Object?>> _subscriptions;

  void select(String pileId) {
    if (state.piles.any((pile) => pile.id == pileId)) {
      emit(state.copyWith(currentId: pileId, shelfShown: false));
    }
  }

  void showShelf() => emit(state.copyWith(shelfShown: true));

  void arrive(Book book, {bool bought = false}) => emit(
    state.copyWith(
      currentId: book.pileId,
      landing: () => book,
      landingBought: bought,
      shelfShown: false,
    ),
  );

  void receive(AddBookResult result) => switch (result.outcome) {
    AddBookOutcome.added => arrive(result.book),
    AddBookOutcome.bought => arrive(result.book, bought: true),
    AddBookOutcome.goTo => seek(result.book),
  };

  void seek(Book book) => emit(
    book.status == BookStatus.reading
        ? state.copyWith(sought: () => book)
        : state.copyWith(
            currentId: book.pileId,
            shelfShown: false,
            sought: () => book,
          ),
  );

  void found() => emit(state.copyWith(sought: () => null));

  void landed() {
    if (state.landing == null) return;
    emit(state.copyWith(landing: () => null, landingBought: false));
  }

  bool canCreate(PileKind kind) =>
      _entitlements.canCreatePile(kind, existing: state.ofKind(kind).length);

  bool get canCreateAny => PileKind.values.any(canCreate);

  Future<Pile?> create(String name, PileKind kind) async {
    if (!canCreate(kind)) return null;
    try {
      final pile = await _piles.createPile(name, kind);
      if (!isClosed) {
        emit(state.copyWith(currentId: pile.id, shelfShown: false));
      }
      return pile;
    } on Object {
      return null;
    }
  }

  Future<bool> rename(String pileId, String name) =>
      _attempt(() => _piles.renamePile(pileId, name));

  Future<bool> delete(String pileId) =>
      _attempt(() => _piles.deletePile(pileId));

  Future<bool> reorder(PileKind kind, List<String> pileIds) {
    final order = [
      for (final group in PileKind.values)
        if (group == kind)
          ...pileIds
        else
          for (final pile in state.ofKind(group)) pile.id,
    ];
    return _attempt(() => _piles.reorderPiles(order));
  }

  Future<bool> _attempt(Future<void> Function() write) async {
    try {
      await write();
      return true;
    } on Object {
      return false;
    }
  }

  void _pilesChanged(List<Pile> piles) {
    final ordered = [
      for (final kind in PileKind.values)
        ...piles.where((pile) => pile.kind == kind).toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
    ];
    final before = state.current;
    final kept = ordered.any((pile) => pile.id == before?.id);
    emit(
      PilesState(
        status: PilesStatus.ready,
        piles: ordered,
        counts: state.counts,
        currentId: kept || before == null
            ? state.currentId
            : before.kind.defaultPileId,
        landing: state.landing,
        landingBought: state.landingBought,
        shelfShown: state.shelfShown,
        sought: state.sought,
      ),
    );
  }

  void _failed(Object error) =>
      emit(state.copyWith(status: PilesStatus.failure));

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    await super.close();
  }
}
