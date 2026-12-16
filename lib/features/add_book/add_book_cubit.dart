import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'add_book_state.dart';

class AddBookCubit extends Cubit<AddBookState> {
  new({
    required this._books,
    required this._catalog,
    required this._covers,
    required this._spineColors,
    required PileRepository piles,
    String pileId = Pile.defaultId,
    DateTime Function() now = DateTime.now,
  }) : _openedOn = pileId,
       super(AddBookState(purchasedAt: _dateOnly(now()), pileId: pileId)) {
    _pileSubscription = piles.watchPiles().listen(_pilesChanged);
  }

  final String _openedOn;

  final BookRepository _books;
  final BookCatalog _catalog;
  final CoverPhotoStore _covers;
  final SpineColorService _spineColors;
  late final StreamSubscription<List<Pile>> _pileSubscription;

  static final _isbnNoise = RegExp('[^0-9Xx]');

  static DateTime _dateOnly(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  void _pilesChanged(List<Pile> allPiles) {
    final chosen = allPiles.where((p) => p.id == state.pileId).firstOrNull;
    emit(
      state.copyWith(
        allPiles: allPiles,
        kind: chosen?.kind,
        pileId: chosen?.id ?? state.kind.defaultPileId,
      ),
    );
  }

  void kindChanged(PileKind kind) {
    if (kind == state.kind) return;
    final openedOn = state.allPiles
        .where((p) => p.id == _openedOn && p.kind == kind)
        .firstOrNull;
    emit(
      state.copyWith(kind: kind, pileId: openedOn?.id ?? kind.defaultPileId),
    );
  }

  void chooseResult(CatalogBook book) => emit(
    state.copyWith(
      step: AddBookStep.confirm,
      draft: BookDraft(
        title: book.title,
        authors: book.authors,
        pageCount: book.pageCount,
        coverUrl: book.coverUrl,
        isbn: book.isbn,
        googleBooksId: book.googleBooksId,
      ),
      lookup: IsbnLookup.idle,
      notFoundIsbn: () => null,
      showTitleError: false,
      saveStatus: SaveStatus.idle,
    ),
  );

  void openScanner() => emit(
    state.copyWith(
      step: AddBookStep.scan,
      lookup: IsbnLookup.idle,
      scannedIsbn: () => null,
    ),
  );

  Future<void> isbnScanned(String isbn) async {
    if (state.lookup == IsbnLookup.lookingUp) return;
    emit(state.copyWith(lookup: IsbnLookup.lookingUp, scannedIsbn: () => isbn));
    final List<CatalogBook> found;
    try {
      found = await _catalog.lookupIsbn(isbn);
    } on Exception {
      if (!isClosed) emit(state.copyWith(lookup: IsbnLookup.failed));
      return;
    }
    if (isClosed) return;
    if (found.isEmpty) {
      enterManually(isbn: isbn);
      emit(state.copyWith(notFoundIsbn: () => isbn));
      return;
    }
    final book = found.first;
    chooseResult(
      CatalogBook(
        googleBooksId: book.googleBooksId,
        title: book.title,
        authors: book.authors,
        pageCount: book.pageCount,
        coverUrl: book.coverUrl,
        isbn: book.isbn ?? isbn,
      ),
    );
  }

  Future<void> retryLookup() async {
    final isbn = state.scannedIsbn;
    if (isbn != null) await isbnScanned(isbn);
  }

  void enterManually({String title = '', String? isbn}) => emit(
    state.copyWith(
      step: AddBookStep.manual,
      draft: BookDraft(title: title.trim(), isbn: isbn),
      lookup: IsbnLookup.idle,
      notFoundIsbn: () => null,
      showTitleError: false,
      saveStatus: SaveStatus.idle,
    ),
  );

  void backToSearch() => emit(
    state.copyWith(
      step: AddBookStep.search,
      lookup: IsbnLookup.idle,
      notFoundIsbn: () => null,
      showTitleError: false,
      coverAccessDenied: () => null,
      saveStatus: SaveStatus.idle,
    ),
  );

  void titleChanged(String title) => emit(
    state.copyWith(
      draft: state.draft.copyWith(title: title),
      showTitleError: state.showTitleError && title.trim().isEmpty,
    ),
  );

  void authorsChanged(String authors) => emit(
    state.copyWith(
      draft: state.draft.copyWith(
        authors: [
          for (final author in authors.split(','))
            if (author.trim().isNotEmpty) author.trim(),
        ],
      ),
    ),
  );

  void pageCountChanged(String pages) {
    final count = int.tryParse(pages.trim());
    emit(
      state.copyWith(
        draft: state.draft.copyWith(
          pageCount: () => count != null && count > 0 ? count : null,
        ),
      ),
    );
  }

  void isbnChanged(String isbn) {
    final cleaned = isbn.replaceAll(_isbnNoise, '').toUpperCase();
    emit(
      state.copyWith(
        draft: state.draft.copyWith(
          isbn: () => cleaned.isEmpty ? null : cleaned,
        ),
      ),
    );
  }

  void priceChanged(String price) {
    final value = double.tryParse(price.replaceAll(',', '').trim());
    emit(
      state.copyWith(
        pricePaid: () => value != null && value >= 0 ? value : null,
      ),
    );
  }

  void purchaseDateChanged(DateTime date) =>
      emit(state.copyWith(purchasedAt: _dateOnly(date)));

  void pileChanged(String pileId) => emit(state.copyWith(pileId: pileId));

  Future<void> pickCover(CoverPhotoSource source) async {
    emit(state.copyWith(coverAccessDenied: () => null));
    try {
      final path = await _covers.pick(source);
      if (path == null || isClosed) return;
      emit(state.copyWith(draft: state.draft.copyWith(coverPath: () => path)));
    } on CoverPhotoAccessDenied catch (e) {
      if (!isClosed) emit(state.copyWith(coverAccessDenied: () => e.source));
    }
  }

  void removeCover() =>
      emit(state.copyWith(draft: state.draft.copyWith(coverPath: () => null)));

  Future<void> save() async {
    if (state.saveStatus == SaveStatus.saving) return;
    final draft = state.draft;
    if (!draft.hasTitle) {
      emit(state.copyWith(showTitleError: true));
      return;
    }
    emit(state.copyWith(saveStatus: SaveStatus.saving));
    final Book book;
    try {
      book = await _books.addBook(
        NewBook(
          title: draft.title.trim(),
          authors: draft.authors,
          pileId: state.pileId,
          pageCount: draft.pageCount,
          coverUrl: draft.coverUrl,
          coverPath: draft.coverPath,
          isbn: draft.isbn,
          googleBooksId: draft.googleBooksId,
          pricePaid: state.bought ? state.pricePaid : null,
          purchasedAt: state.bought ? state.purchasedAt : null,
        ),
      );
    } on Exception {
      if (!isClosed) emit(state.copyWith(saveStatus: SaveStatus.failed));
      return;
    }
    _spineColors.ensureSpineColor(book).ignore();
    if (!isClosed) {
      emit(state.copyWith(saveStatus: SaveStatus.saved, saved: () => book));
    }
  }

  @override
  Future<void> close() async {
    await _pileSubscription.cancel();
    return await super.close();
  }
}
