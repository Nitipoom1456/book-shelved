import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/catalog/measure_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_repository.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/same_book.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/add_book/duplicate_flow.dart';
import 'package:book_shelved/features/book_detail/widgets/bought_sheet.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_dealer.dart';
import 'package:book_shelved/features/explore/explore_recommender.dart';
import 'package:book_shelved/features/explore/explore_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:book_shelved/features/explore/explore_state.dart';

class ExploreCubit extends Cubit<ExploreState> {
  new({
    required this._books,
    required this._explore,
    required this._catalog,
    required this._spineColors,
    required this._entitlements,
    required PileRepository piles,
    this._preferThai = false,
    String pileId = Pile.defaultWishId,
    this._now = DateTime.now,
  }) : _dealer = ExploreDealer(_catalog, _explore),
       super(
         ExploreState(perDay: _entitlements.swipesPerDay, openedOn: pileId),
       ) {
    _subscriptions = [
      piles.watchPiles().listen((piles) => emit(state.copyWith(piles: piles))),
      _entitlements.watch().listen((_) => recount()),
    ];
  }

  static const booksToSkipGenres = 3;
  static const _refillAt = 4;
  static const _onScreen = 2;

  final BookRepository _books;
  final ExploreRepository _explore;
  final BookCatalog _catalog;
  final SpineColorService _spineColors;
  final EntitlementService _entitlements;
  final bool _preferThai;
  final DateTime Function() _now;
  final ExploreDealer _dealer;
  late final List<StreamSubscription<Object?>> _subscriptions;

  List<ExploreSwipe> _swipes = [];
  final _swipedHere = <String>{};
  Timer? _midnight;
  int _round = 0;
  bool _dealing = false;
  bool _exhausted = false;

  Future<void> start() async {
    final library = await _library();
    final genres = await _explore.genres();
    _swipes = await _explore.swipes();
    if (isClosed) return;
    recount();
    if (library.length < booksToSkipGenres && genres.isEmpty) {
      emit(state.copyWith(stage: ExploreStage.picking));
    } else {
      await _open();
    }
  }

  void toggleGenre(ExploreGenre genre) {
    final picked = {...state.picked};
    if (!picked.remove(genre)) {
      if (state.genresPicked) return;
      picked.add(genre);
    }
    emit(state.copyWith(picked: picked));
  }

  Future<void> confirmGenres() async {
    if (!state.genresPicked || state.stage != ExploreStage.picking) return;
    emit(state.copyWith(stage: ExploreStage.loading));
    await _explore.saveGenres(state.picked);
    await _open();
  }

  void recount() {
    if (isClosed) return;
    final now = _now();
    _midnight?.cancel();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      recount,
    );
    emit(
      state.copyWith(
        perDay: () => _entitlements.swipesPerDay,
        used: _swipes.where((swipe) => _isToday(swipe.at, now)).length,
      ),
    );
  }

  static bool _isToday(DateTime at, DateTime now) {
    final local = at.toLocal();
    final today = now.toLocal();
    return local.year == today.year &&
        local.month == today.month &&
        local.day == today.day;
  }

  Future<void> resumed() async {
    recount();
    if (state.offline) await retry();
  }

  Future<void> retry() async {
    _exhausted = false;
    if (state.cards.isEmpty) emit(state.copyWith(stage: ExploreStage.loading));
    await _refill();
  }

  bool swipe(SwipeDirection direction) {
    final card = state.top;
    if (card == null || state.busy) return false;
    _swipedHere.add(_titleOf(card));
    emit(
      state.copyWith(
        cards: state.cards.sublist(1),
        busy: true,
        used: state.used + 1,
        last: () => SwipeStep(card: card, direction: direction),
      ),
    );
    unawaited(_check(card, direction));
    return true;
  }

  Future<void> undo() async {
    final last = state.last;
    final swipeId = last?.swipeId;
    if (last == null || swipeId == null || state.busy) return;
    emit(state.copyWith(busy: true));
    try {
      if (last.added case final book?) await _books.undoAdd(book.id);
      await _explore.takeBack(swipeId);
    } on Exception {
      if (isClosed) return;
      emit(
        state.copyWith(
          busy: false,
          last: () => null,
          failures: state.failures + 1,
        ),
      );
      return;
    }
    _swipes.removeWhere((swipe) => swipe.id == swipeId);
    if (isClosed) return;
    emit(
      state.copyWith(
        wished: [
          for (final book in state.wished)
            if (book.id != last.added?.id) book,
        ],
      ),
    );
    _giveBack(last.card);
  }

  void keepDuplicate() {
    if (state.last case final last?) _giveBack(last.card);
  }

  Future<void> addAnotherCopy() async {
    final last = state.last;
    if (last == null) return;
    emit(state.copyWith(duplicate: () => null));
    await _settle(last.card, last.direction);
  }

  Future<void> goToDuplicate() => _leaveWith(AddBookOutcome.goTo);

  Future<bool> returnDuplicateToPile() =>
      _move(_books.bringBack, AddBookOutcome.added);

  Future<bool> buyDuplicate(Purchase purchase) => _move(
    (book) => _books.markBought(
      book.id,
      price: purchase.price,
      purchasedAt: purchase.purchasedAt,
      targetPileId: purchase.pileId,
    ),
    AddBookOutcome.bought,
  );

  Future<CatalogBook> details(CatalogBook book) async {
    final id = book.googleBooksId;
    if (book.description != null || id == null) return book;
    try {
      return await _catalog.volume(id) ?? book;
    } on CatalogException {
      return book;
    }
  }

  static String _titleOf(ExploreCard card) =>
      SameBook.normalize(card.book.title);

  Future<List<Book>> _library() =>
      _books.booksWithStatus({...BookStatus.values});

  Future<ExploreRecommender> _recommender() async => ExploreRecommender(
    library: await _library(),
    swipes: _swipes,
    genres: await _explore.genres(),
    preferThai: _preferThai,
    now: _now(),
  );

  Future<void> _open() async {
    final saved = await _dealer.saved(await _recommender());
    if (isClosed) return;
    if (saved.isNotEmpty) {
      emit(state.copyWith(stage: ExploreStage.ready, cards: saved));
    }
    final matched = saved.where((card) => card.reason is! FavouriteReason);
    final speaksThai = saved.any(
      (card) => card.book.language == ExploreRecommender.thai,
    );
    final enough =
        matched.length >= ExploreDealer.offlineCards &&
        (speaksThai || !_preferThai);
    if (!enough) await _refill();
  }

  Future<void> _refill() async {
    if (_dealing || _exhausted) return;
    _dealing = true;
    final Deal deal;
    try {
      deal = await _dealer.deal(await _recommender(), from: _round);
    } finally {
      _dealing = false;
    }
    if (isClosed) return;
    final kept = state.cards.take(_onScreen).toList();
    final taken = {..._swipedHere, ...kept.map(_titleOf)};
    final cards = [
      ...kept,
      for (final card in deal.cards)
        if (!taken.contains(_titleOf(card))) card,
    ];
    _round = deal.next;
    _exhausted = !deal.offline && cards.length <= state.cards.length;
    emit(
      state.copyWith(
        stage: ExploreStage.ready,
        offline: deal.offline,
        cards: deal.offline
            ? cards.take(ExploreDealer.offlineCards).toList()
            : cards,
      ),
    );
  }

  Future<void> _check(ExploreCard card, SwipeDirection direction) async {
    if (direction != SwipeDirection.skip) {
      final Book? owned;
      try {
        owned = await _books.findDuplicate(
          isbn: card.book.isbn,
          title: card.book.title,
          authors: card.book.authors,
        );
      } on Exception {
        return _failed(card);
      }
      if (isClosed) return;
      if (owned != null) return emit(state.copyWith(duplicate: () => owned));
    }
    await _settle(card, direction);
  }

  Future<void> _settle(ExploreCard card, SwipeDirection direction) async {
    ExploreSwipe? swipe;
    Book? added;
    try {
      swipe = await _record(card, direction);
      added = await _add(card.book, direction);
    } on Exception {
      if (swipe != null) await _forget(swipe);
      return _failed(card);
    }
    if (isClosed) return;
    final settled = SwipeStep(
      card: card,
      direction: direction,
      swipeId: swipe.id,
      added: added,
    );
    emit(
      state.copyWith(
        busy: false,
        last: () => settled,
        wished: [...state.wished, if (direction == SwipeDirection.want) ?added],
      ),
    );
    recount();
    if (state.cards.length <= _refillAt && !state.offline) await _refill();
  }

  Future<ExploreSwipe> _record(
    ExploreCard card,
    SwipeDirection direction,
  ) async {
    final swipe = await _explore.record(
      card.book,
      direction,
      reason: card.reason.name,
    );
    _swipes.add(swipe);
    return swipe;
  }

  Future<void> _forget(ExploreSwipe swipe) async {
    _swipes.remove(swipe);
    try {
      await _explore.takeBack(swipe.id);
    } on Exception {
      return;
    }
  }

  Future<Book?> _add(CatalogBook book, SwipeDirection direction) async {
    final pileId = switch (direction) {
      SwipeDirection.skip => null,
      SwipeDirection.want => state.wishPile?.id ?? Pile.defaultWishId,
      SwipeDirection.have => Pile.defaultId,
    };
    if (pileId == null) return null;
    final added = await _books.addBook(
      NewBook(
        title: book.title,
        authors: book.authors,
        pileId: pileId,
        pageCount: book.pageCount,
        coverUrl: book.coverUrl,
        isbn: book.isbn,
        googleBooksId: book.googleBooksId,
        categories: book.categories,
        dimensions: book.dimensions,
      ),
    );
    _spineColors.ensureSpineColor(added).ignore();
    _catalog.measure(added, _books).ignore();
    return added;
  }

  Future<bool> _move(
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
    await _leaveWith(outcome, moved);
    return true;
  }

  Future<void> _leaveWith(AddBookOutcome outcome, [Book? moved]) async {
    final book = moved ?? state.duplicate;
    final last = state.last;
    if (book == null || last == null) return;
    try {
      await _record(last.card, last.direction);
    } on Exception {
      if (isClosed) return;
    }
    if (isClosed) return;
    emit(
      state.copyWith(
        duplicate: () => null,
        leaving: (book: book, outcome: outcome),
      ),
    );
  }

  void _failed(ExploreCard card) {
    if (isClosed) return;
    emit(state.copyWith(failures: state.failures + 1));
    _giveBack(card);
  }

  void _giveBack(ExploreCard card) {
    _swipedHere.remove(_titleOf(card));
    emit(
      state.copyWith(
        cards: [card, ...state.cards],
        busy: false,
        last: () => null,
        duplicate: () => null,
      ),
    );
    recount();
  }

  @override
  Future<void> close() async {
    _midnight?.cancel();
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    return await super.close();
  }
}
