import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/features/pile/pile_state.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:book_shelved/features/pile/pile_state.dart';

enum DeskMove { moved, deskFull, failed }

class PileCubit extends Cubit<PileState> {
  new({
    required this._books,
    required this._piles,
    required this._spineColors,
    this._pileId = Pile.defaultId,
    this._now = DateTime.now,
  }) : super(const PileState()) {
    _subscriptions = [
      _books
          .watchPile(_pileId)
          .listen(
            (pile) => emit(
              state.copyWith(
                status: PileStatus.ready,
                pile: pile,
                asOf: _now(),
              ),
            ),
            onError: _failed,
          ),
      _books.watchDesk().listen(
        (desk) => emit(state.copyWith(desk: desk)),
        onError: _failed,
      ),
      _piles.watchScatter(_pileId).listen(_scatterChanged, onError: _failed),
    ];
  }

  final BookRepository _books;
  final PileRepository _piles;
  final String _pileId;
  final SpineColorService _spineColors;
  final DateTime Function() _now;
  late final List<StreamSubscription<Object?>> _subscriptions;
  final Set<String> _colorRequested = {};

  void spineShown(Book book) {
    if (book.spineColor != null) return;
    if (book.coverUrl == null && book.coverPath == null) return;
    if (!_colorRequested.add(book.id)) return;
    _spineColors.ensureSpineColor(book).ignore();
  }

  void justAdded(String bookId) => emit(state.copyWith(landing: () => bookId));

  void landingStarted() {
    if (state.landing != null) emit(state.copyWith(landing: () => null));
  }

  void smash() {
    if (state.status != PileStatus.ready ||
        state.pile.isEmpty ||
        state.scattered ||
        state.smashRequested) {
      return;
    }
    emit(state.copyWith(smashRequested: true));
  }

  void smashFrom(Map<String, ScatterPose> start) =>
      emit(state.copyWith(smashRequested: false, smashFrom: () => start));

  Future<void> scattered(List<ScatterPosition> positions) async {
    final stacked = {for (final book in state.pile) book.id};
    try {
      await _piles.saveScatter(_pileId, [
        for (final position in positions)
          if (stacked.contains(position.bookId)) position,
      ]);
    } on Exception {
      return;
    }
  }

  Future<void> restack() {
    emit(state.copyWith(smashRequested: false, smashFrom: () => null));
    return _piles.resetOrder(_pileId);
  }

  void _scatterChanged(List<ScatterPosition> positions) => emit(
    state.copyWith(
      scatter: {for (final position in positions) position.bookId: position},
      smashFrom: positions.isEmpty ? null : () => null,
    ),
  );

  Future<DeskMove> startReading(String bookId) async {
    if (state.deskFull) return DeskMove.deskFull;
    return await _move(bookId, BookStatus.reading);
  }

  Future<DeskMove> putBack(String bookId) => _move(bookId, BookStatus.dong);

  Future<DeskMove> _move(String bookId, BookStatus status) async {
    try {
      await _books.changeStatus(bookId, status);
      return DeskMove.moved;
    } on DeskFull {
      return DeskMove.deskFull;
    } on Exception {
      return DeskMove.failed;
    }
  }

  void _failed(Object error) {
    emit(state.copyWith(status: PileStatus.failure));
  }

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    await super.close();
  }
}
