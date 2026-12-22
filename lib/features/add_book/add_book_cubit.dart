import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/borrow_cover.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/catalog/measure_book.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/add_book/duplicate_flow.dart';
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

  bool _anotherCopy = false;
  Future<void> Function()? _addAnyway;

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

  Future<bool> _alreadyOwned({
    required Future<void> Function() addAnyway,
    String? isbn,
    String? title,
    List<String> authors = const [],
  }) async {
    if (_anotherCopy) return false;
    final Book? owned;
    try {
      owned = await _books.findDuplicate(
        isbn: isbn,
        title: title,
        authors: authors,
      );
    } on Exception {
      return false;
    }
    if (owned == null) return false;
    if (isClosed) return true;
    _addAnyway = addAnyway;
    emit(
      state.copyWith(
        duplicate: () => owned,
        lookup: IsbnLookup.idle,
        saveStatus: SaveStatus.idle,
      ),
    );
    return true;
  }

  void keepDuplicate() {
    _addAnyway = null;
    emit(state.copyWith(duplicate: () => null));
  }

  Future<void> addAnotherCopy() async {
    final addAnyway = _addAnyway;
    _anotherCopy = true;
    keepDuplicate();
    await addAnyway?.call();
  }

  void goToDuplicate() {
    final book = state.duplicate;
    if (book != null) _done(book, AddBookOutcome.goTo);
  }

  Future<bool> returnDuplicateToPile() =>
      _moveDuplicate(_books.bringBack, AddBookOutcome.added);

  Future<bool> buyDuplicate({
    required DateTime purchasedAt,
    required String pileId,
    double? price,
  }) => _moveDuplicate(
    (book) => _books.markBought(
      book.id,
      price: price,
      purchasedAt: purchasedAt,
      targetPileId: pileId,
    ),
    AddBookOutcome.bought,
  );

  Future<bool> _moveDuplicate(
    Future<Book> Function(Book book) move,
    AddBookOutcome outcome,
  ) async {
    final book = state.duplicate;
    if (book == null) return false;
    final Book moved;
    try {
      moved = await move(book);
    } on Exception {
      return false;
    }
    if (!isClosed) _done(moved, outcome);
    return true;
  }

  void _done(Book book, AddBookOutcome outcome) => emit(
    state.copyWith(
      saveStatus: SaveStatus.saved,
      saved: () => book,
      outcome: outcome,
      duplicate: () => null,
    ),
  );

  Future<void> chooseResult(CatalogBook book) async {
    final owned = await _alreadyOwned(
      isbn: book.isbn,
      title: book.title,
      authors: book.authors,
      addAnyway: () async => _confirm(book),
    );
    if (!owned && !isClosed) _confirm(book);
  }

  void _confirm(CatalogBook book) {
    emit(
      state.copyWith(
        step: AddBookStep.confirm,
        draft: BookDraft(
          title: book.title,
          authors: book.authors,
          pageCount: book.pageCount,
          coverUrl: book.coverUrl,
          isbn: book.isbn,
          googleBooksId: book.googleBooksId,
          categories: book.categories,
          dimensions: book.dimensions,
        ),
        lookup: IsbnLookup.idle,
        notFoundIsbn: () => null,
        showTitleError: false,
        saveStatus: SaveStatus.idle,
      ),
    );
    final id = book.googleBooksId;
    if (id != null && book.dimensions.isEmpty) _measure(id).ignore();
    _borrowCover(book).ignore();
  }

  Future<void> _borrowCover(CatalogBook book) async {
    final cover = await _catalog.borrowCover(book);
    if (cover == null || !_stillConfirming(book.googleBooksId)) return;
    if (state.draft.coverPath != null) return;
    emit(
      state.copyWith(
        draft: state.draft.copyWith(borrowedCoverUrl: () => cover),
      ),
    );
  }

  void removeBorrowedCover() => emit(
    state.copyWith(draft: state.draft.copyWith(borrowedCoverUrl: () => null)),
  );

  bool _stillConfirming(String? googleBooksId) =>
      !isClosed &&
      state.draft.googleBooksId == googleBooksId &&
      state.saveStatus != SaveStatus.saved;

  Future<void> _measure(String googleBooksId) async {
    final dimensions = await _catalog.dimensionsOf(googleBooksId);
    if (dimensions == null || !_stillConfirming(googleBooksId)) return;
    emit(state.copyWith(draft: state.draft.copyWith(dimensions: dimensions)));
  }

  void openScanner() {
    _anotherCopy = false;
    emit(
      state.copyWith(
        step: AddBookStep.scan,
        lookup: IsbnLookup.idle,
        scannedIsbn: () => null,
      ),
    );
  }

  Future<void> isbnScanned(String isbn) async {
    if (state.lookup == IsbnLookup.lookingUp || state.duplicate != null) return;
    if (isbn != state.scannedIsbn) _anotherCopy = false;
    emit(state.copyWith(lookup: IsbnLookup.lookingUp, scannedIsbn: () => isbn));
    final owned = await _alreadyOwned(
      isbn: isbn,
      addAnyway: () => _lookUp(isbn),
    );
    if (!owned && !isClosed) await _lookUp(isbn);
  }

  Future<void> _lookUp(String isbn) async {
    emit(state.copyWith(lookup: IsbnLookup.lookingUp));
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
    await chooseResult(book.isbn == null ? book.copyWith(isbn: isbn) : book);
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

  void backToSearch() {
    _anotherCopy = false;
    emit(
      state.copyWith(
        step: AddBookStep.search,
        lookup: IsbnLookup.idle,
        notFoundIsbn: () => null,
        showTitleError: false,
        coverAccessDenied: () => null,
        saveStatus: SaveStatus.idle,
      ),
    );
  }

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

  void priceChanged(String price) =>
      emit(state.copyWith(pricePaid: () => parsePrice(price)));

  void purchaseDateChanged(DateTime date) =>
      emit(state.copyWith(purchasedAt: _dateOnly(date)));

  void pileChanged(String pileId) => emit(state.copyWith(pileId: pileId));

  Future<void> pickCover(CoverPhotoSource source) async {
    emit(state.copyWith(coverAccessDenied: () => null));
    try {
      final path = await _covers.pick(source);
      if (path == null || isClosed) return;
      emit(
        state.copyWith(
          draft: state.draft.copyWith(
            coverPath: () => path,
            borrowedCoverUrl: () => null,
          ),
        ),
      );
    } on CoverPhotoAccessDenied catch (e) {
      if (!isClosed) emit(state.copyWith(coverAccessDenied: () => e.source));
    }
  }

  void removeCover() =>
      emit(state.copyWith(draft: state.draft.copyWith(coverPath: () => null)));

  void sizeChanged(SizeClass? sizeClass) => emit(
    state.copyWith(draft: state.draft.copyWith(sizeClass: () => sizeClass)),
  );

  void spinePhotoChanged(String? photo) => emit(
    state.copyWith(draft: state.draft.copyWith(spinePhoto: () => photo)),
  );

  Future<void> save() async {
    if (state.saveStatus == SaveStatus.saving) return;
    final draft = state.draft;
    if (!draft.hasTitle) {
      emit(state.copyWith(showTitleError: true));
      return;
    }
    emit(state.copyWith(saveStatus: SaveStatus.saving));
    if (state.step == AddBookStep.manual &&
        await _alreadyOwned(
          isbn: draft.isbn,
          title: draft.title,
          authors: draft.authors,
          addAnyway: save,
        )) {
      return;
    }
    final Book book;
    try {
      book = await _books.addBook(
        NewBook(
          title: draft.title.trim(),
          authors: draft.authors,
          pileId: state.pileId,
          pageCount: draft.pageCount,
          coverUrl: draft.coverUrl ?? draft.borrowedCoverUrl,
          coverPath: draft.coverPath,
          isbn: draft.isbn,
          googleBooksId: draft.googleBooksId,
          categories: draft.categories,
          dimensions: draft.dimensions,
          sizeClass: draft.sizeClass,
          spinePhoto: draft.spinePhoto,
          pricePaid: state.bought ? state.pricePaid : null,
          purchasedAt: state.bought ? state.purchasedAt : null,
        ),
      );
    } on Exception {
      if (!isClosed) emit(state.copyWith(saveStatus: SaveStatus.failed));
      return;
    }
    _spineColors.ensureSpineColor(book).ignore();
    _catalog.measure(book, _books).ignore();
    if (!isClosed) _done(book, AddBookOutcome.added);
  }

  @override
  Future<void> close() async {
    await _pileSubscription.cancel();
    return await super.close();
  }
}
