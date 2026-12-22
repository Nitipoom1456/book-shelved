import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/same_book.dart';
import 'package:book_shelved/features/explore/explore_card.dart';

class _Interest {
  double weight = 0;
  double _strongest = 0;
  ExploreReason? reason;

  void add(double weight, ExploreReason reason) {
    this.weight += weight;
    if (weight <= _strongest) return;
    _strongest = weight;
    this.reason = reason;
  }
}

class ExploreRecommender {
  new({
    required this.library,
    required this.swipes,
    required this.now,
    this.genres = const {},
    this.preferThai = false,
  }) {
    for (final book in library) {
      final weight = _weightOf(book);
      if (weight <= 0) continue;
      final reason = switch (book.rating) {
        final stars? when stars >= lovedFrom => RatedReason(book.title, stars),
        _ => SimilarReason(book.title),
      };
      for (final author in book.authors) {
        _authorNames.putIfAbsent(SameBook.normalize(author), () => author);
        _interest(_authors, author).add(weight, reason);
      }
      for (final category in book.categories) {
        _subjectNames.putIfAbsent(SameBook.normalize(category), () => category);
        _interest(_subjects, category).add(weight / 2, reason);
      }
    }
    for (final genre in genres) {
      _subjectNames[SameBook.normalize(genre.subject)] = genre.subject;
      _interest(_subjects, genre.subject).add(_genreWeight, GenreReason(genre));
    }
  }

  static const lovedFrom = 4;
  static const returnsAfter = Duration(days: 90);
  static const authorsPerRound = 3;
  static const subjectsPerRound = 2;
  static const _genreWeight = 3.0;
  static const _authorFactor = 2.0;
  static const _thaiBonus = 2.0;
  static const _coverBonus = 0.5;
  static const thai = 'th';
  static const english = 'en';
  static final _subtitle = RegExp(r'[:(\[].*$');

  final List<Book> library;
  final List<ExploreSwipe> swipes;
  final DateTime now;
  final Set<ExploreGenre> genres;
  final bool preferThai;

  final _authors = <String, _Interest>{};
  final _subjects = <String, _Interest>{};
  final _authorNames = <String, String>{};
  final _subjectNames = <String, String>{};

  late final Set<String> _owned = {
    for (final book in library) SameBook.normalize(book.title),
  };
  late final Map<String, ExploreSwipe> _swiped = {
    for (final swipe in swipes) ...{
      swipe.bookKey: swipe,
      SameBook.normalize(swipe.title): swipe,
    },
  };

  static _Interest _interest(Map<String, _Interest> of, String name) =>
      of.putIfAbsent(SameBook.normalize(name), _Interest.new);

  static double _weightOf(Book book) => switch ((book.rating, book.status)) {
    (final stars?, _) when stars >= lovedFrom => stars.toDouble(),
    (3, _) => 2,
    (_?, _) => 0,
    (null, BookStatus.dnf) => 0,
    (null, BookStatus.finished || BookStatus.reading) => 2,
    (null, BookStatus.dong || BookStatus.wish) => 1,
  };

  static List<String> _strongest(
    Map<String, _Interest> interests,
    Map<String, String> names,
  ) => [
    for (final entry
        in interests.entries.toList()..sort((a, b) {
          final byWeight = b.value.weight.compareTo(a.value.weight);
          return byWeight != 0 ? byWeight : a.key.compareTo(b.key);
        }))
      names[entry.key]!,
  ];

  List<String> get _languages => [if (preferThai) thai, english];

  List<BrowseQuery> queries({int round = 0}) => [
    for (final language in _languages) ...[
      for (final author in _strongest(
        _authors,
        _authorNames,
      ).skip(round * authorsPerRound).take(authorsPerRound))
        BrowseQuery.author(author, language: language),
      ..._strongest(_subjects, _subjectNames)
          .map((subject) => _about(subject, language, round))
          .nonNulls
          .take(subjectsPerRound),
    ],
  ];

  static BrowseQuery? _about(String subject, String language, int page) {
    if (language != thai) {
      return BrowseQuery.subject(subject, language: language, page: page);
    }
    final genre = ExploreGenre.ofSubject(subject);
    return genre == null
        ? null
        : BrowseQuery.subject(
            genre.subject,
            word: genre.thaiWord,
            shelf: genre.thaiShelf,
            language: thai,
            page: page,
          );
  }

  List<ExploreCard> rank(
    List<CatalogBook> found, {
    List<CatalogBook> favourites = const [],
  }) {
    final waiting = <String, (ExploreCard, double)>{};
    void consider(CatalogBook book, {required bool favourite}) {
      final title = SameBook.normalize(book.title);
      if (waiting.containsKey(title) || !_wanted(book, title)) return;
      final (interest, matched) = favourite && !preferThai
          ? (0.0, null)
          : _match(book);
      final reason = matched ?? (favourite ? const FavouriteReason() : null);
      if (reason == null) return;
      final score =
          interest +
          (preferThai && book.language == thai ? _thaiBonus : 0) +
          (book.coverUrl == null ? 0 : _coverBonus);
      waiting[title] = (ExploreCard(book: book, reason: reason), score);
    }

    for (final book in favourites) {
      consider(book, favourite: true);
    }
    for (final book in found) {
      if (book.isbn != null && _readable(book)) {
        consider(book, favourite: false);
      }
    }
    return _spread(waiting.values.toList());
  }

  static List<ExploreCard> _spread(List<(ExploreCard, double)> scored) {
    final left = [...scored];
    final shown = <String, int>{};
    double worth((ExploreCard, double) entry) {
      final repeats = entry.$1.book.authors
          .map((author) => shown[SameBook.normalize(author)] ?? 0)
          .fold(0, (a, b) => a + b);
      return entry.$2 / (1 + repeats);
    }

    final ranked = <ExploreCard>[];
    while (left.isNotEmpty) {
      var best = 0;
      for (var i = 1; i < left.length; i++) {
        if (worth(left[i]) > worth(left[best])) best = i;
      }
      final (card, _) = left.removeAt(best);
      ranked.add(card);
      for (final author in card.book.authors) {
        shown.update(
          SameBook.normalize(author),
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    return ranked;
  }

  (double, ExploreReason?) _match(CatalogBook book) {
    final authors = [
      for (final author in book.authors) ?_authors[SameBook.normalize(author)],
    ];
    final subjects = [
      for (final category in book.categories)
        ?_subjects[SameBook.normalize(category)],
    ]..sort((a, b) => b.weight.compareTo(a.weight));
    final byAuthor = authors.fold<double>(0, (sum, a) => sum + a.weight);
    final subject = subjects.firstOrNull;
    return (
      byAuthor * _authorFactor + (subject?.weight ?? 0),
      authors.firstOrNull?.reason ?? subject?.reason,
    );
  }

  bool _readable(CatalogBook book) =>
      book.language == null || _languages.contains(book.language);

  bool _wanted(CatalogBook book, String title) {
    final stem = SameBook.normalize(book.title.replaceFirst(_subtitle, ''));
    if (_owned.contains(title) || _owned.contains(stem)) return false;
    final swipe =
        _swiped[ExploreSwipe.keyOf(book)] ??
        _swiped[book.googleBooksId] ??
        _swiped[title] ??
        _swiped[stem];
    return swipe == null || _mayReturn(swipe);
  }

  bool _mayReturn(ExploreSwipe swipe) {
    if (swipe.direction != SwipeDirection.skip) return false;
    if (now.difference(swipe.at) < returnsAfter) return false;
    final authors = swipe.authors.map(SameBook.normalize).toSet();
    return library.any(
      (book) =>
          (book.rating ?? 0) >= lovedFrom &&
          book.finishes.any((read) => read.finishedAt.isAfter(swipe.at)) &&
          book.authors.map(SameBook.normalize).any(authors.contains),
    );
  }
}
