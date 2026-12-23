import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class SpineFinishScope extends InheritedWidget {
  const new({
    required this.unlocked,
    required this.piles,
    required super.child,
    super.key,
  });

  final bool unlocked;
  final Map<String, SpineFinish> piles;

  static SpineFinish of(BuildContext context, Book book) {
    if (!_drawn(book)) return SpineFinish.plain;
    final scope = context
        .dependOnInheritedWidgetOfExactType<SpineFinishScope>();
    if (scope == null || !scope.unlocked) return SpineFinish.plain;
    return shown(book, piles: scope.piles);
  }

  static SpineFinish shown(
    Book book, {
    required Map<String, SpineFinish> piles,
  }) => _drawn(book)
      ? book.spineFinish ?? piles[book.pileId] ?? SpineFinish.plain
      : SpineFinish.plain;

  static bool _drawn(Book book) =>
      book.status != BookStatus.wish && book.spinePhoto == null;

  @override
  bool updateShouldNotify(SpineFinishScope oldWidget) =>
      unlocked != oldWidget.unlocked || !mapEquals(piles, oldWidget.piles);
}
