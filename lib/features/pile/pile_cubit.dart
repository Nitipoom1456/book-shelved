import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/features/pile/pile_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:book_shelved/features/pile/pile_state.dart';

class PileCubit extends Cubit<PileState> {
  new({
    required BookRepository books,
    required this._spineColors,
    String pileId = Pile.defaultId,
    this._now = DateTime.now,
  }) : super(const PileState()) {
    _subscriptions = [
      books
          .watchPile(pileId)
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
      books.watchDesk().listen(
        (desk) => emit(state.copyWith(desk: desk)),
        onError: _failed,
      ),
    ];
  }

  final SpineColorService _spineColors;
  final DateTime Function() _now;
  late final List<StreamSubscription<List<Book>>> _subscriptions;
  final Set<String> _colorRequested = {};

  void spineShown(Book book) {
    if (book.spineColor != null) return;
    if (book.coverUrl == null && book.coverPath == null) return;
    if (!_colorRequested.add(book.id)) return;
    _spineColors.ensureSpineColor(book).ignore();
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
