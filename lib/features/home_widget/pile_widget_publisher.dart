import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/spine/spine_photo_store.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/home_widget/pile_card.dart';
import 'package:book_shelved/features/home_widget/pile_picture.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

class PileWidgetPublisher {
  new({
    required this._books,
    required this._piles,
    required this._entitlements,
    required this._photos,
    required this._widgets,
    this._now = DateTime.now,
    this._locale = deviceLocale,
  });

  static const settle = Duration(seconds: 1);

  final BookRepository _books;
  final PileRepository _piles;
  final EntitlementService _entitlements;
  final SpinePhotoStore _photos;
  final HomeWidgets _widgets;
  final DateTime Function() _now;
  final Locale Function() _locale;
  List<StreamSubscription<Object?>> _subscriptions = const [];
  AppLifecycleListener? _lifecycle;
  Timer? _settling;
  Future<void> _queue = Future.value();
  List<Book>? _unread;
  List<Book>? _pile;
  List<Pile>? _all;
  _Shown? _shown;

  void start() {
    _subscriptions = [
      _books.watchUnread().listen((books) {
        _unread = books;
        _changed();
      }, onError: _ignored),
      _books.watchPile(Pile.defaultId).listen((books) {
        _pile = books;
        _changed();
      }, onError: _ignored),
      _piles.watchPiles().listen((piles) {
        _all = piles;
        _changed();
      }, onError: _ignored),
      _entitlements.watch().listen((_) => _changed(), onError: _ignored),
    ];
    _lifecycle = AppLifecycleListener(onResume: _changed, onInactive: flush);
  }

  static void _ignored(Object _) {}

  void _changed() => _settling ??= Timer(settle, flush);

  Future<void> flush() {
    _settling?.cancel();
    _settling = null;
    return _queue = _queue.then((_) => _publish());
  }

  Future<void> _publish() async {
    final unread = _unread;
    final pile = _pile;
    final all = _all;
    if (unread == null || pile == null || all == null) return;
    final now = _now();
    final locale = _locale();
    final unlocked = _entitlements.canUseHomeWidget;
    final finishes = {for (final pile in all) pile.id: ?pile.spineFinish};
    final shown = _Shown([
      locale,
      unlocked,
      if (unlocked) ...[CalendarDay.of(now), unread, pile, finishes],
    ]);
    if (shown == _shown) return;
    _shown = shown;
    try {
      await _widgets.show(
        PileCard.of(
          l10n: lookupAppLocalizations(locale),
          unlocked: unlocked,
          unread: unread,
          pile: pile,
        ),
        picture: unlocked && pile.isNotEmpty
            ? await PilePicture(
                topFirst: pile,
                finishes: finishes,
                now: now,
                readPhoto: _photos.read,
              ).png()
            : null,
      );
    } on Object {
      _shown = null;
    }
  }

  Future<void> close() async {
    _settling?.cancel();
    _lifecycle?.dispose();
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    await _queue;
  }
}

class _Shown extends Equatable {
  const new(this.props);

  @override
  final List<Object?> props;
}
