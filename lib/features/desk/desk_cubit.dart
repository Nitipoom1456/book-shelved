import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DeskMove { moved, deskFull, notBought, failed }

class DeskState extends Equatable {
  const new({this.books = const [], this.loaded = false, this.failed = false});

  final List<Book> books;
  final bool loaded;
  final bool failed;

  bool get full => books.length >= deskCapacity;

  @override
  List<Object?> get props => [books, loaded, failed];
}

class DeskCubit extends Cubit<DeskState> {
  new({required this._books}) : super(const DeskState()) {
    _subscription = _books.watchDesk().listen(
      (books) => emit(DeskState(books: books, loaded: true)),
      onError: (Object _) =>
          emit(DeskState(books: state.books, loaded: true, failed: true)),
    );
  }

  final BookRepository _books;
  late final StreamSubscription<List<Book>> _subscription;

  Future<DeskMove> startReading(Book book) async {
    if (book.status == BookStatus.wish) return DeskMove.notBought;
    if (state.full) return DeskMove.deskFull;
    return await _move(book.id, BookStatus.reading);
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

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
