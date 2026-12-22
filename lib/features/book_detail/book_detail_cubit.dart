import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/features/book_detail/book_detail_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:book_shelved/features/book_detail/book_detail_state.dart';

class BookDetailCubit extends Cubit<BookDetailState> {
  new({
    required this._books,
    required String bookId,
    PileRepository? piles,
    Book? initial,
    DateTime Function() now = DateTime.now,
  }) : super(
         BookDetailState(
           asOf: now(),
           status: initial == null
               ? BookDetailStatus.loading
               : BookDetailStatus.ready,
           book: initial,
         ),
       ) {
    _subscriptions = [
      _books.watchBook(bookId).listen(_bookChanged, onError: _failed),
      _books.watchDesk().listen(
        (desk) => emit(state.copyWith(deskCount: desk.length)),
        onError: _failed,
      ),
      if (piles != null) ...[
        piles.watchPiles().listen(
          (piles) => emit(state.copyWith(piles: piles)),
          onError: _failed,
        ),
        piles.watchStackCounts().listen(
          (counts) => emit(state.copyWith(pileCounts: counts)),
          onError: _failed,
        ),
      ],
    ];
  }

  final BookRepository _books;
  late final List<StreamSubscription<Object?>> _subscriptions;

  Future<void> startReading() => _changeStatus(BookStatus.reading);

  Future<void> finish() => _changeStatus(BookStatus.finished);

  Future<void> giveUp() => _changeStatus(BookStatus.dnf);

  Future<void> keepReading() => _changeStatus(BookStatus.reading);

  Future<void> backToPile() => _changeStatus(BookStatus.dong);

  Future<void> review({int? rating, String notes = ''}) async {
    if (rating != state.book?.rating) {
      await _save((id) => _books.rate(id, rating));
    }
    await saveNotes(notes);
  }

  Future<void> rate(int rating) {
    final current = state.book?.rating;
    return _save((id) => _books.rate(id, current == rating ? null : rating));
  }

  Future<void> saveNotes(String notes) {
    final current = state.book?.notes ?? '';
    if (notes.trim() == current) return Future.value();
    return _save((id) => _books.saveNotes(id, notes));
  }

  Future<Book?> markBought({
    required DateTime purchasedAt,
    required String pileId,
    double? price,
  }) async {
    if (state.busy) return null;
    return await _save(
      (id) => _books.markBought(
        id,
        price: price,
        purchasedAt: purchasedAt,
        targetPileId: pileId,
      ),
      busy: true,
      purchase: true,
    );
  }

  Future<void> moveTo(String pileId) {
    if (state.book?.pileId == pileId) return Future.value();
    return _save((id) => _books.moveToPile(id, pileId));
  }

  Future<void> changeSize(SizeClass? sizeClass) =>
      _save((id) => _books.setSizeClass(id, sizeClass));

  Future<void> changeSpinePhoto(String? photo) =>
      _save((id) => _books.setSpinePhoto(id, photo));

  void problemShown() {
    if (state.problem == null) return;
    emit(state.copyWith(problem: () => null));
  }

  Future<void> _changeStatus(BookStatus status) async {
    if (state.busy) return;
    await _save((id) => _books.changeStatus(id, status), busy: true);
  }

  Future<Book?> _save(
    Future<Book> Function(String id) change, {
    bool busy = false,
    bool purchase = false,
  }) async {
    final book = state.book;
    if (book == null || isClosed) return null;
    if (busy) emit(state.copyWith(busy: true, problem: () => null));
    try {
      final saved = await change(book.id);
      if (isClosed) return null;
      emit(
        purchase
            ? state.copyWith(purchased: true)
            : state.copyWith(book: saved, busy: false),
      );
      return saved;
    } on DeskFull {
      if (isClosed) return null;
      emit(
        state.copyWith(busy: false, problem: () => BookDetailProblem.deskFull),
      );
      return null;
    } on Object {
      if (isClosed) return null;
      emit(
        state.copyWith(
          busy: false,
          problem: () => BookDetailProblem.saveFailed,
        ),
      );
      return null;
    }
  }

  void _bookChanged(Book? book) {
    if (state.purchased) return;
    emit(
      book == null
          ? state.copyWith(status: BookDetailStatus.notFound)
          : state.copyWith(status: BookDetailStatus.ready, book: book),
    );
  }

  void _failed(Object error) {
    if (state.book != null) return;
    emit(state.copyWith(status: BookDetailStatus.failure));
  }

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    await super.close();
  }
}
