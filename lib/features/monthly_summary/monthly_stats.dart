import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:equatable/equatable.dart';

class MonthlyStats extends Equatable {
  const new({
    required this.month,
    required this.added,
    required this.finished,
    required this.heightBefore,
    required this.heightAfter,
  });

  factory of(DateTime month, Iterable<Book> books, DateTime Function() clock) {
    final start = DateTime(month.year, month.month);
    final next = DateTime(month.year, month.month + 1);
    final now = clock();
    final end = now.isBefore(next) ? now : next;
    bool within(DateTime? at) =>
        at != null && !at.isBefore(start) && at.isBefore(end);
    final library = [
      for (final book in books)
        if (book.status != BookStatus.wish) book,
    ];
    return MonthlyStats(
      month: start,
      added: library.where((book) => within(joinedPile(book))).length,
      finished: library
          .expand((book) => book.finishes)
          .where((read) => within(read.finishedAt))
          .length,
      heightBefore: PileHeight.centimeters(
        library.where((book) => inPileAt(book, start)),
      ),
      heightAfter: PileHeight.centimeters(
        library.where((book) => inPileAt(book, end)),
      ),
    );
  }

  final DateTime month;
  final int added;
  final int finished;
  final double heightBefore;
  final double heightAfter;

  bool get active => added > 0 || finished > 0;

  int get shorterCentimeters => heightBefore.round() - heightAfter.round();

  static DateTime joinedPile(Book book) {
    final bought = book.purchasedAt;
    return bought != null && bought.isAfter(book.addedAt)
        ? bought
        : book.addedAt;
  }

  static bool inPileAt(Book book, DateTime at) =>
      waitingSince(book, at) != null;

  static DateTime? waitingSince(Book book, DateTime at) {
    var joined = joinedPile(book);
    var since = book.purchasedAt ?? book.addedAt;
    DateTime? leftBy(DateTime? left) =>
        joined.isBefore(at) && (left == null || !left.isBefore(at))
        ? since
        : null;
    for (final read in book.pastReads) {
      final left = read.startedAt ?? read.finishedAt;
      if (!left.isBefore(at)) return leftBy(left);
      joined = since = read.returnedAt ?? read.finishedAt;
    }
    return leftBy(book.startedAt);
  }

  @override
  List<Object?> get props => [
    month,
    added,
    finished,
    heightBefore,
    heightAfter,
  ];
}
