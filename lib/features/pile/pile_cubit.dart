import 'dart:async';
import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/features/pile/pile_state.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:book_shelved/features/pile/pile_state.dart';

class PileCubit extends Cubit<PileState> {
  new({
    required this._books,
    required this._piles,
    required this._spineColors,
    required this._entitlements,
    this._pileId = Pile.defaultId,
    this._kind = PileKind.dong,
    this._now = DateTime.now,
    math.Random? random,
  }) : _random = random ?? math.Random(),
       super(const PileState()) {
    _cap = _entitlements.maxBooksPerPile(_kind);
    _subscriptions = [
      _books.watchPile(_pileId).listen(_pileChanged, onError: _failed),
      _piles.watchScatter(_pileId).listen(_scatterChanged, onError: _failed),
    ];
  }

  static const _arrivingAbove = -1.0;

  final BookRepository _books;
  final PileRepository _piles;
  final String _pileId;
  final PileKind _kind;
  final EntitlementService _entitlements;
  int? _cap;
  String? _held;
  final SpineColorService _spineColors;
  final DateTime Function() _now;
  final math.Random _random;
  late final List<StreamSubscription<Object?>> _subscriptions;
  final Set<String> _colorRequested = {};
  List<Book> _pile = const [];
  List<ScatterPosition> _rows = const [];
  bool _pileLoaded = false;
  bool _scatterLoaded = false;
  final _arriving = <String>{};
  List<String>? _editOrder;
  List<String> _editStart = const [];
  final _gathered = <String>{};

  void spineShown(Book book) {
    if (book.spineColor != null) return;
    if (book.coverUrl == null && book.coverPath == null) return;
    if (!_colorRequested.add(book.id)) return;
    _spineColors.ensureSpineColor(book).ignore();
  }

  void justAdded(String bookId, {bool bought = false}) {
    _held = bookId;
    if (state.overflow.contains(bookId)) _publish();
    emit(state.copyWith(landing: () => bookId, landingBought: bought));
  }

  void seek(String bookId) =>
      emit(state.copyWith(sought: () => bookId, ringed: () => null));

  void found(String bookId) => emit(
    state.copyWith(
      sought: () => null,
      ringed: () => state.rearranging ? null : bookId,
    ),
  );

  void ringFaded() => emit(state.copyWith(ringed: () => null));

  bool get spillsOnLanding {
    final held = _held;
    if (held == null) return false;
    return _overflowOf(_pile, state.scatter, held: null).contains(held);
  }

  void landed(String bookId) {
    if (_held != bookId) return;
    _held = null;
    _publish();
  }

  void closeOverflowCard() => emit(state.copyWith(overflowCardClosed: true));

  bool get limitChanged => _entitlements.maxBooksPerPile(_kind) != _cap;

  void entitlementChanged() {
    if (!limitChanged) return;
    final before = state.overflow;
    _cap = _entitlements.maxBooksPerPile(_kind);
    final moved = !setEquals(
      before,
      _overflowOf(_pile, state.scatter, held: _held),
    );
    _publish(arrangement: moved ? state.arrangement + 1 : null);
  }

  void landingStarted() {
    if (state.landing == null) return;
    emit(state.copyWith(landing: () => null, landingBought: false));
  }

  void smash() {
    if (!state.canSmash) return;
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

  Future<void> defaultOrder() async {
    if (!state.canArrange) return;
    _pile = [..._pile]..sort(Book.byDongAgeNewestFirst);
    _held = null;
    _rows = const [];
    _arriving.clear();
    _publish(arrangement: state.arrangement + 1);
    await _save(() => _piles.resetOrder(_pileId));
  }

  Future<void> shuffle() async {
    if (!state.canArrange) return;
    final current = [for (final book in state.pile) book.id];
    var order = [...current]..shuffle(_random);
    if (current.length > 1) {
      while (listEquals(order, current)) {
        order = [...current]..shuffle(_random);
      }
    }
    _pile = _inOrder(_pile, order);
    _rows = const [];
    _arriving.clear();
    _held = null;
    _publish(arrangement: state.arrangement + 1);
    await _save(() async {
      await _piles.reorder(_pileId, order);
      await _piles.clearScatter(_pileId);
    });
  }

  void startRearranging() {
    if (!state.canArrange) return;
    _editStart = [for (final book in state.pile) book.id];
    _editOrder = [for (final book in state.stack) book.id];
    _publish(rearranging: true);
  }

  void moveInStack(String bookId, int index) {
    final order = _editOrder;
    if (order == null || !order.remove(bookId)) return;
    order.insert(index.clamp(0, order.length), bookId);
    _publish();
  }

  void gather(String bookId) {
    final order = _editOrder;
    if (order == null || !state.scatter.containsKey(bookId)) return;
    _gathered.add(bookId);
    order
      ..remove(bookId)
      ..insert(0, bookId);
    _publish(arrangement: state.arrangement + 1);
  }

  Future<void> doneRearranging() async {
    if (_editOrder == null) return;
    final order = [for (final book in state.pile) book.id];
    final gathered = _gathered.isNotEmpty;
    final changed = gathered || !listEquals(order, _editStart);
    _pile = _inOrder(_pile, order);
    _rows = [
      for (final row in _rows)
        if (!_gathered.contains(row.bookId)) row,
    ];
    final rows = _rows;
    _editOrder = null;
    _gathered.clear();
    _publish(rearranging: false);
    if (!changed) return;
    await _save(() async {
      await _piles.reorder(_pileId, order);
      if (gathered) await _piles.saveScatter(_pileId, rows);
    });
  }

  Future<void> _save(Future<void> Function() write) async {
    try {
      await write();
    } on Exception {
      return;
    }
  }

  void _pileChanged(List<Book> pile) {
    if (_pileLoaded && _scatterLoaded && _fallsIntoScatter) {
      final known = {for (final book in _pile) book.id};
      _arriving.addAll([
        for (final book in pile)
          if (!known.contains(book.id)) book.id,
      ]);
    }
    _pile = pile;
    _pileLoaded = true;
    _publish(status: PileStatus.ready, asOf: _now());
  }

  bool get _fallsIntoScatter =>
      state.smashFrom == null && state.stack.isEmpty && state.floor.isNotEmpty;

  void _scatterChanged(List<ScatterPosition> positions) {
    _rows = positions;
    _scatterLoaded = true;
    _publish(clearFall: positions.isNotEmpty);
  }

  void _publish({
    PileStatus? status,
    DateTime? asOf,
    bool? rearranging,
    int? arrangement,
    bool clearFall = false,
  }) {
    final ids = {for (final book in _pile) book.id};
    final rows = {for (final row in _rows) row.bookId: row};
    _arriving.removeWhere((id) => !ids.contains(id) || rows.containsKey(id));
    _gathered.removeWhere((id) => !ids.contains(id));
    final scatter = {
      for (final MapEntry(key: id, value: row) in rows.entries)
        if (ids.contains(id) && !_gathered.contains(id)) id: row,
      for (final id in _arriving)
        id: ScatterPosition(bookId: id, x: 0.5, y: _arrivingAbove, angle: 0),
    };
    final overflow = _overflowOf(_pile, scatter, held: _held);
    emit(
      state.copyWith(
        status: status,
        asOf: asOf,
        pile: _arranged(_pile, scatter),
        scatter: scatter,
        overflow: overflow,
        overflowCardClosed: overflow.isEmpty ? false : null,
        smashFrom: clearFall ? () => null : null,
        rearranging: rearranging,
        arrangement: arrangement,
      ),
    );
  }

  Set<String> _overflowOf(
    List<Book> pile,
    Map<String, ScatterPosition> scatter, {
    required String? held,
  }) {
    final cap = _cap;
    if (cap == null) return const {};
    final stacked = [
      for (final book in pile)
        if (!scatter.containsKey(book.id) && book.id != held) book,
    ]..sort(Book.byArrival);
    return {for (final book in stacked.skip(cap)) book.id};
  }

  List<Book> _arranged(List<Book> pile, Map<String, ScatterPosition> floor) {
    final order = _editOrder;
    if (order == null) return pile;
    return [
      ..._inOrder([
        for (final book in pile)
          if (!floor.containsKey(book.id)) book,
      ], order),
      for (final book in pile)
        if (floor.containsKey(book.id)) book,
    ];
  }

  static List<Book> _inOrder(List<Book> books, List<String> order) {
    final byId = {for (final book in books) book.id: book};
    final placed = order.toSet();
    return [
      for (final book in books)
        if (!placed.contains(book.id)) book,
      for (final id in order) ?byId[id],
    ];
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
