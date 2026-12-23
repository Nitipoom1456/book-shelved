import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PaywallTask { price, buy, restore }

class PaywallState extends Equatable {
  const new({
    required this.isOpen,
    required this.owned,
    this.books = const [],
    this.price,
    this.task,
    this.answer,
  });

  final bool isOpen;
  final bool owned;
  final List<Book> books;
  final String? price;
  final PaywallTask? task;
  final ({PaywallTask task, PurchaseOutcome outcome})? answer;

  bool get busy => task != null;

  @override
  List<Object?> get props => [isOpen, owned, books, price, task, answer];
}

class PaywallCubit extends Cubit<PaywallState> {
  new(this._shop, this._entitlements, this._books)
    : super(
        PaywallState(isOpen: _shop.isOpen, owned: _isOwned(_entitlements)),
      ) {
    _changes = _entitlements.watch().listen((_) => _show());
    if (_shop.isOpen) loadPrice().ignore();
    _loadBooks().ignore();
  }

  final LifetimeShop _shop;
  final EntitlementService _entitlements;
  final BookRepository _books;
  late final StreamSubscription<Entitlement> _changes;

  static bool _isOwned(EntitlementService service) =>
      service.current == Entitlement.lifetime;

  Future<void> loadPrice() async {
    if (state.busy) return;
    _show(task: () => PaywallTask.price);
    final price = await _shop.price();
    _show(price: price, task: () => null);
  }

  Future<void> buy() => _run(PaywallTask.buy, _shop.buy);

  Future<void> restore() => _run(PaywallTask.restore, _shop.restore);

  Future<void> _run(
    PaywallTask task,
    Future<PurchaseOutcome> Function() action,
  ) async {
    if (state.busy || state.owned || isClosed) return;
    _show(task: () => task, answer: () => null);
    final outcome = await action();
    _show(task: () => null, answer: () => (task: task, outcome: outcome));
  }

  Future<void> _loadBooks() async {
    final waiting = await _books.booksWithStatus({BookStatus.dong});
    _show(books: waiting);
  }

  void _show({
    List<Book>? books,
    String? price,
    PaywallTask? Function()? task,
    ({PaywallTask task, PurchaseOutcome outcome})? Function()? answer,
  }) {
    if (isClosed) return;
    emit(
      PaywallState(
        isOpen: state.isOpen,
        owned: _isOwned(_entitlements),
        books: books ?? state.books,
        price: price ?? state.price,
        task: task == null ? state.task : task(),
        answer: answer == null ? state.answer : answer(),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await super.close();
  }
}
