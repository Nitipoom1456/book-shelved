import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/reading_goal_repository.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:flutter/widgets.dart';

class PileRecorder {
  new(this._books, this._goals, {this._now = DateTime.now});

  final BookRepository _books;
  final ReadingGoalRepository _goals;
  final DateTime Function() _now;
  StreamSubscription<List<Book>>? _unread;
  AppLifecycleListener? _lifecycle;
  PileMeasure? _pile;
  PileSnapshot? _saved;

  void start() {
    _unread = _books.watchUnread().listen((books) {
      _pile = PileMeasure.of(books);
      _record().ignore();
    }, onError: (Object _) {});
    _lifecycle = AppLifecycleListener(onResume: () => _record().ignore());
  }

  Future<void> _record() async {
    final pile = _pile;
    if (pile == null) return;
    final snapshot = PileSnapshot(
      day: CalendarDay.of(_now()),
      books: pile.books,
      centimeters: pile.centimeters,
    );
    if (snapshot == _saved) return;
    _saved = snapshot;
    try {
      await _goals.recordSnapshot(snapshot);
    } on Object {
      if (_saved == snapshot) _saved = null;
    }
  }

  Future<void> close() async {
    _lifecycle?.dispose();
    await _unread?.cancel();
  }
}
