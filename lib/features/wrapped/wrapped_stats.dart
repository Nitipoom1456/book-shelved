import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/features/monthly_summary/monthly_stats.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:equatable/equatable.dart';

sealed class WrappedSlide extends Equatable {
  const new();
}

final class StillInPileSlide extends WrappedSlide {
  const new({required this.books, required this.pages, required this.oldest});

  final int books;
  final int pages;
  final List<Book> oldest;

  @override
  List<Object?> get props => [books, pages, oldest];
}

final class MoneyInPileSlide extends WrappedSlide {
  const new({
    required this.baht,
    required this.paidBooks,
    required this.oldestReceipt,
  });

  final double baht;
  final int paidBooks;
  final DateTime? oldestReceipt;

  @override
  List<Object?> get props => [baht, paidBooks, oldestReceipt];
}

final class PriciestSlide extends WrappedSlide {
  const new({required this.book, required this.daysInPile});

  final Book book;
  final int daysInPile;

  @override
  List<Object?> get props => [book, daysInPile];
}

final class LongestReadSlide extends WrappedSlide {
  const new({
    required this.book,
    required this.days,
    required this.startedAt,
    required this.finishedAt,
  });

  final Book book;
  final int days;
  final DateTime startedAt;
  final DateTime finishedAt;

  double? get pagesPerDay => switch (book.pageCount) {
    final pages? when pages > 0 => pages / days,
    _ => null,
  };

  @override
  List<Object?> get props => [book, days, startedAt, finishedAt];
}

final class LongestInPileSlide extends WrappedSlide {
  const new({required this.book, required this.days});

  final Book book;
  final int days;

  @override
  List<Object?> get props => [book, days];
}

final class TopAuthorSlide extends WrappedSlide {
  const new({required this.authors, required this.books});

  final List<String> authors;
  final int books;

  @override
  List<Object?> get props => [authors, books];
}

final class GaveUpSlide extends WrappedSlide {
  const new({required this.titles});

  final List<String> titles;

  @override
  List<Object?> get props => [titles];
}

enum HeightComparison {
  cat(45),
  you(170),
  door(200),
  giraffe(550);

  new(this.centimeters);

  final double centimeters;

  static HeightComparison nearest(double centimeters) => values.reduce(
    (best, next) =>
        (next.centimeters - centimeters).abs() <
            (best.centimeters - centimeters).abs()
        ? next
        : best,
  );
}

final class PileHeightSlide extends WrappedSlide {
  const new({required this.centimeters});

  final double centimeters;

  HeightComparison get comparison => HeightComparison.nearest(centimeters);

  @override
  List<Object?> get props => [centimeters];
}

final class FinishedVsAddedSlide extends WrappedSlide {
  const new({required this.finished, required this.added});

  final int finished;
  final int added;

  @override
  List<Object?> get props => [finished, added];
}

class WrappedYear extends Equatable {
  const new({required this.year, required this.finished, required this.added});

  final int year;
  final int finished;
  final int added;

  @override
  List<Object?> get props => [year, finished, added];
}

class WrappedStats extends Equatable {
  const new({
    required this.year,
    required this.slides,
    required this.coverColors,
  });

  factory of(int year, Iterable<Book> books, DateTime Function() clock) {
    final start = DateTime(year);
    final end = DateTime(year + 1);
    final now = clock();
    final asOf = now.isBefore(end) ? now : end;
    bool within(DateTime? at) =>
        at != null && !at.isBefore(start) && at.isBefore(asOf);
    final library = [
      for (final book in books)
        if (book.status != BookStatus.wish) book,
    ];
    final added = [
      for (final book in library)
        if (within(MonthlyStats.joinedPile(book))) book,
    ];
    final finished = [
      for (final book in library)
        for (final read in book.finishes)
          if (within(read.finishedAt)) (book: book, read: read),
    ];
    if (added.isEmpty && finished.isEmpty) {
      return WrappedStats(year: year, slides: const [], coverColors: const []);
    }
    final pile = [
      for (final book in library)
        if (MonthlyStats.inPileAt(book, asOf)) book,
    ]..sort((a, b) => _longestWaitingFirst(a, b, asOf));
    final gaveUp = [
      for (final book in library)
        if (book.status == BookStatus.dnf && within(book.finishedAt)) book,
    ]..sort((a, b) => a.finishedAt!.compareTo(b.finishedAt!));
    return WrappedStats(
      year: year,
      slides: [
        ?_stillInPile(pile),
        ?_moneyInPile(pile),
        ?_priciest(library, within, asOf),
        ?_longestRead(finished),
        if (pile.firstOrNull case final oldest?)
          LongestInPileSlide(book: oldest, days: _daysWaiting(oldest, asOf)),
        ?_topAuthor({for (final (:book, read: _) in finished) book}),
        if (gaveUp.isNotEmpty)
          GaveUpSlide(titles: [for (final book in gaveUp) book.title]),
        if (pile.isNotEmpty)
          PileHeightSlide(centimeters: PileHeight.centimeters(pile)),
        FinishedVsAddedSlide(finished: finished.length, added: added.length),
      ],
      coverColors: [
        ...{
          for (final (:book, read: _) in finished) ?book.spineColor,
          for (final book in added) ?book.spineColor,
        },
      ].take(coverColorCount).toList(),
    );
  }

  static const coverColorCount = 4;

  final int year;
  final List<WrappedSlide> slides;
  final List<int> coverColors;

  bool get isEmpty => slides.isEmpty;

  static List<WrappedYear> years(
    Iterable<Book> books,
    DateTime Function() clock,
  ) {
    final now = clock();
    final candidates = {
      for (final book in books)
        if (book.status != BookStatus.wish) ...[
          MonthlyStats.joinedPile(book).toLocal().year,
          for (final read in book.pastReads) read.finishedAt.toLocal().year,
          if (book.finishedAt case final finished?) finished.toLocal().year,
        ],
    }.where((year) => year <= now.year).toList()..sort((a, b) => b - a);
    return [
      for (final year in candidates)
        if (WrappedStats.of(year, books, clock).slides.lastOrNull
            case FinishedVsAddedSlide(:final finished, :final added))
          WrappedYear(year: year, finished: finished, added: added),
    ];
  }

  static DateTime _since(Book book, DateTime asOf) =>
      MonthlyStats.waitingSince(book, asOf) ?? book.dongSince;

  static int _daysWaiting(Book book, DateTime asOf) =>
      _days(_since(book, asOf), asOf);

  static int _longestWaitingFirst(Book a, Book b, DateTime asOf) {
    final bySince = _since(a, asOf).compareTo(_since(b, asOf));
    return bySince != 0 ? bySince : a.id.compareTo(b.id);
  }

  static int _days(DateTime from, DateTime to) {
    DateTime day(DateTime moment) {
      final local = moment.toLocal();
      return DateTime.utc(local.year, local.month, local.day);
    }

    final days = day(to).difference(day(from)).inDays;
    return days < 0 ? 0 : days;
  }

  static StillInPileSlide? _stillInPile(List<Book> pile) {
    if (pile.isEmpty) return null;
    return StillInPileSlide(
      books: pile.length,
      pages: pile.fold(0, (total, book) => total + (book.pageCount ?? 0)),
      oldest: pile.take(oldestSpines).toList(),
    );
  }

  static const oldestSpines = 6;

  static MoneyInPileSlide? _moneyInPile(List<Book> pile) {
    final paid = [
      for (final book in pile)
        if ((book.pricePaid ?? 0) > 0) book,
    ];
    if (paid.isEmpty) return null;
    final receipts = [for (final book in paid) ?book.purchasedAt]..sort();
    return MoneyInPileSlide(
      baht: paid.fold(0, (total, book) => total + book.pricePaid!),
      paidBooks: paid.length,
      oldestReceipt: receipts.firstOrNull,
    );
  }

  static PriciestSlide? _priciest(
    List<Book> library,
    bool Function(DateTime?) within,
    DateTime asOf,
  ) {
    final bought = [
      for (final book in library)
        if (within(book.purchasedAt) && (book.pricePaid ?? 0) > 0) book,
    ];
    if (bought.isEmpty) return null;
    final book = bought.reduce((best, next) {
      final byPrice = next.pricePaid!.compareTo(best.pricePaid!);
      if (byPrice != 0) return byPrice > 0 ? next : best;
      return next.purchasedAt!.isBefore(best.purchasedAt!) ? next : best;
    });
    return PriciestSlide(book: book, daysInPile: _daysWaiting(book, asOf));
  }

  static LongestReadSlide? _longestRead(
    List<({Book book, BookRead read})> finished,
  ) {
    LongestReadSlide? longest;
    for (final (:book, read: BookRead(:startedAt, :finishedAt)) in finished) {
      if (startedAt == null) continue;
      final days = _days(startedAt, finishedAt);
      final read = LongestReadSlide(
        book: book,
        days: days < 1 ? 1 : days,
        startedAt: startedAt,
        finishedAt: finishedAt,
      );
      if (longest == null ||
          read.days > longest.days ||
          (read.days == longest.days &&
              finishedAt.isBefore(longest.finishedAt))) {
        longest = read;
      }
    }
    return longest;
  }

  static TopAuthorSlide? _topAuthor(Set<Book> finished) {
    final counts = <String, int>{};
    for (final book in finished) {
      for (final author in {...book.authors.map((name) => name.trim())}) {
        if (author.isNotEmpty) counts[author] = (counts[author] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return null;
    final most = counts.values.reduce((a, b) => a > b ? a : b);
    return TopAuthorSlide(
      authors: [
        for (final MapEntry(:key, :value) in counts.entries)
          if (value == most) key,
      ]..sort(),
      books: most,
    );
  }

  @override
  List<Object?> get props => [year, slides, coverColors];
}
