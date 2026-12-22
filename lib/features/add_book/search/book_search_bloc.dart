import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/features/add_book/search/book_search_event.dart';
import 'package:book_shelved/features/add_book/search/book_search_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

export 'book_search_event.dart';
export 'book_search_state.dart';

class BookSearchBloc extends Bloc<BookSearchEvent, BookSearchState> {
  new(
    this._catalog, {
    this._thaiFirst = false,
    Duration debounce = defaultDebounce,
  }) : super(const BookSearchIdle()) {
    on<QueryChanged>(
      _onQueryChanged,
      transformer: _debounceRestartable(debounce),
    );
  }

  static const defaultDebounce = Duration(milliseconds: 300);
  static final _isbn = RegExp(r'^(\d{13}|\d{9}[\dXx])$');

  final BookCatalog _catalog;
  final bool _thaiFirst;

  static EventTransformer<E> _debounceRestartable<E>(Duration duration) {
    return (events, mapper) =>
        restartable<E>().call(events.debounce(duration), mapper);
  }

  List<CatalogBook> _ordered(List<CatalogBook> books) => _thaiFirst
      ? [
          ...books.where((book) => book.isThai),
          ...books.where((book) => !book.isThai),
        ]
      : books;

  Future<void> _onQueryChanged(
    QueryChanged event,
    Emitter<BookSearchState> emit,
  ) async {
    final query = event.query.trim();
    if (query.isEmpty) {
      emit(const BookSearchIdle());
      return;
    }
    emit(BookSearchLoading(query));
    try {
      final books = _isbn.hasMatch(query.replaceAll(RegExp(r'[\s-]'), ''))
          ? await _catalog.lookupIsbn(query)
          : await _catalog.search(query);
      emit(
        books.isEmpty
            ? BookSearchEmpty(query)
            : BookSearchResults(query, _ordered(books)),
      );
    } on Exception {
      emit(BookSearchError(query));
    }
  }
}
