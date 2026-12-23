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
    if (book.status == BookStatus.wish || book.spinePhoto != null) {
      return SpineFinish.plain;
    }
    final scope = context
        .dependOnInheritedWidgetOfExactType<SpineFinishScope>();
    if (scope == null || !scope.unlocked) return SpineFinish.plain;
    return book.spineFinish ?? scope.piles[book.pileId] ?? SpineFinish.plain;
  }

  @override
  bool updateShouldNotify(SpineFinishScope oldWidget) =>
      unlocked != oldWidget.unlocked || !mapEquals(piles, oldWidget.piles);
}
