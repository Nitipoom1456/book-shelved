import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_recommender.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 12, 20);

Book _owned(
  String title, {
  List<String> authors = const [],
  List<String> categories = const [],
  BookStatus status = BookStatus.dong,
  int? rating,
  DateTime? finishedAt,
}) => Book(
  id: title,
  title: title,
  authors: authors,
  categories: categories,
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026),
  rating: rating,
  finishedAt: finishedAt,
);

int _isbns = 0;

CatalogBook _found(
  String title, {
  List<String> authors = const ['Someone'],
  List<String> categories = const [],
  String? language,
  String? isbn,
}) => CatalogBook(
  title: title,
  authors: authors,
  categories: categories,
  language: language,
  isbn: isbn ?? '978${(_isbns++).toString().padLeft(10, '0')}',
);

ExploreSwipe _swipe(
  CatalogBook book,
  SwipeDirection direction, {
  required DateTime at,
}) => ExploreSwipe(
  id: book.title,
  bookKey: ExploreSwipe.keyOf(book),
  title: book.title,
  authors: book.authors,
  direction: direction,
  at: at,
);

ExploreRecommender _recommender({
  List<Book> library = const [],
  List<ExploreSwipe> swipes = const [],
  Set<ExploreGenre> genres = const {},
  bool preferThai = false,
}) => ExploreRecommender(
  library: library,
  swipes: swipes,
  genres: genres,
  preferThai: preferThai,
  now: _now,
);

List<String> _titles(List<ExploreCard> cards) => [
  for (final card in cards) card.book.title,
];

void main() {
  group('rank', () {
    test('an author rated 5 comes before one only owned', () {
      final recommender = _recommender(
        library: [
          _owned('Emma', authors: ['Austen']),
          _owned(
            'Dune',
            authors: ['Herbert'],
            status: BookStatus.finished,
            rating: 5,
          ),
        ],
      );

      final cards = recommender.rank([
        _found('Persuasion', authors: ['Austen']),
        _found('Dune Messiah', authors: ['Herbert']),
      ]);

      expect(_titles(cards), ['Dune Messiah', 'Persuasion']);
      expect(cards.first.reason, const RatedReason('Dune', 5));
      expect(cards.last.reason, const SimilarReason('Emma'));
    });

    test('books by an author they disliked are not suggested', () {
      final recommender = _recommender(
        library: [
          _owned(
            'Bad',
            authors: ['Hack'],
            status: BookStatus.finished,
            rating: 1,
          ),
          _owned('Dropped', authors: ['Bore'], status: BookStatus.dnf),
        ],
      );

      expect(
        recommender.rank([
          _found('Bad 2', authors: ['Hack']),
          _found('Dropped 2', authors: ['Bore']),
        ]),
        isEmpty,
      );
    });

    test(
      'Thai editions come first when preferred, and are left out if not',
      () {
        final found = [
          _found('English', categories: ['History'], language: 'en'),
          _found('ไทย', categories: ['History'], language: 'th'),
          _found('Français', categories: ['History'], language: 'fr'),
        ];
        final genres = {ExploreGenre.history};

        expect(
          _titles(_recommender(genres: genres, preferThai: true).rank(found)),
          ['ไทย', 'English'],
        );
        expect(_titles(_recommender(genres: genres).rank(found)), ['English']);
      },
    );

    test('one author does not fill the top of the stack', () {
      final recommender = _recommender(
        library: [
          _owned('A0', authors: ['A'], rating: 5, status: BookStatus.finished),
          _owned('B0', authors: ['B'], rating: 4, status: BookStatus.finished),
        ],
      );

      final cards = recommender.rank([
        _found('A1', authors: ['A']),
        _found('A2', authors: ['A']),
        _found('B1', authors: ['B']),
      ]);

      expect(_titles(cards), ['A1', 'B1', 'A2']);
    });

    test('leaves out owned books in any edition, and repeats', () {
      final recommender = _recommender(
        library: [
          _owned('Dune', authors: ['Herbert']),
        ],
      );

      final cards = recommender.rank([
        _found('DUNE', authors: ['Herbert']),
        _found('Dune (Movie Tie-In)', authors: ['Herbert']),
        _found('Dune: A Novel', authors: ['Herbert']),
        _found('Heretics', authors: ['Herbert']),
        _found('Heretics', authors: ['Herbert']),
      ]);

      expect(_titles(cards), ['Heretics']);
    });

    test('favourites fill in after books with a match', () {
      final recommender = _recommender(genres: {ExploreGenre.history});

      final cards = recommender.rank(
        [
          _found('Found', categories: ['History']),
          _found('Unrelated'),
        ],
        favourites: const [
          CatalogBook(title: 'ปีศาจ', authors: ['เสนีย์'], language: 'th'),
        ],
      );

      expect(_titles(cards), ['Found', 'ปีศาจ']);
      expect(cards.first.reason, const GenreReason(ExploreGenre.history));
      expect(cards.last.reason, const FavouriteReason());
    });
  });

  test(
    'a Thai favourite in a picked genre leads only when Thai is preferred',
    () {
      final found = [
        _found('Found', categories: ['History'], language: 'en'),
      ];
      const favourites = [
        CatalogBook(title: 'ไทย', categories: ['History'], language: 'th'),
      ];
      List<String> ranked({required bool preferThai}) => _titles(
        _recommender(
          genres: {ExploreGenre.history},
          preferThai: preferThai,
        ).rank(found, favourites: favourites),
      );

      expect(ranked(preferThai: true), ['ไทย', 'Found']);
      expect(ranked(preferThai: false), ['Found', 'ไทย']);
    },
  );

  group('swiped books', () {
    final book = _found('Children of Dune', authors: ['Herbert']);
    final longAgo = _now.subtract(const Duration(days: 90));
    final finishedSince = _owned(
      'Dune',
      authors: ['Herbert'],
      status: BookStatus.finished,
      rating: 5,
      finishedAt: _now.subtract(const Duration(days: 3)),
    );

    List<ExploreCard> rank(
      SwipeDirection direction,
      DateTime at,
      Book library,
    ) => _recommender(
      library: [library],
      swipes: [_swipe(book, direction, at: at)],
    ).rank([book]);

    test('a skip returns after 90 days with a new loved book', () {
      expect(rank(SwipeDirection.skip, longAgo, finishedSince), hasLength(1));
    });

    test('a skip stays away for the first 90 days', () {
      final at = longAgo.add(const Duration(seconds: 1));

      expect(rank(SwipeDirection.skip, at, finishedSince), isEmpty);
    });

    test('a skip stays away when nothing new was loved since', () {
      final before = _owned(
        'Dune',
        authors: ['Herbert'],
        status: BookStatus.finished,
        rating: 5,
        finishedAt: longAgo.subtract(const Duration(days: 1)),
      );
      final liked = _owned(
        'Dune',
        authors: ['Herbert'],
        status: BookStatus.finished,
        rating: 3,
        finishedAt: _now,
      );

      expect(rank(SwipeDirection.skip, longAgo, before), isEmpty);
      expect(rank(SwipeDirection.skip, longAgo, liked), isEmpty);
    });

    test('a wanted or owned book never returns', () {
      expect(rank(SwipeDirection.want, longAgo, finishedSince), isEmpty);
      expect(rank(SwipeDirection.have, longAgo, finishedSince), isEmpty);
    });

    test('another edition of a skipped title stays away too', () {
      final other = _found('Children of Dune', authors: ['Herbert']);

      final cards = _recommender(
        library: [
          _owned('Dune', authors: ['Herbert']),
        ],
        swipes: [_swipe(book, SwipeDirection.skip, at: _now)],
      ).rank([other]);

      expect(cards, isEmpty);
    });
  });

  group('queries', () {
    test('asks Thai first when preferred, best authors first', () {
      final recommender = _recommender(
        library: [
          _owned('Emma', authors: ['Austen']),
          _owned('Dune', authors: ['Herbert'], rating: 5),
        ],
        genres: {ExploreGenre.history},
        preferThai: true,
      );

      expect(recommender.queries(), const [
        BrowseQuery.author('Herbert', language: 'th'),
        BrowseQuery.author('Austen', language: 'th'),
        BrowseQuery.subject(
          'History',
          word: 'ไทย',
          shelf: 'History',
          language: 'th',
        ),
        BrowseQuery.author('Herbert', language: 'en'),
        BrowseQuery.author('Austen', language: 'en'),
        BrowseQuery.subject('History', language: 'en'),
      ]);
    });

    test('every genre has a Thai word to search with', () {
      final thai = RegExp(r'^[\u0E00-\u0E7F]+$');
      for (final genre in ExploreGenre.values) {
        final query = _recommender(
          genres: {genre},
          preferThai: true,
        ).queries().first;

        expect(query.word, matches(thai), reason: genre.name);
        expect(query.subject, genre.subject);
        expect(query.language, 'th');
      }
    });

    test('a category without a Thai word is asked in English only', () {
      final recommender = _recommender(
        library: [
          _owned('A', categories: ['Gardening'], rating: 5),
          _owned('B', categories: ['Computers'], rating: 5),
          _owned('C', categories: ['fiction']),
        ],
        preferThai: true,
      );

      expect(recommender.queries(), const [
        BrowseQuery.subject(
          'Fiction',
          word: 'รางวัล',
          shelf: 'Fiction',
          language: 'th',
        ),
        BrowseQuery.subject('Computers', language: 'en'),
        BrowseQuery.subject('Gardening', language: 'en'),
      ]);
    });

    test('the next round turns the subject page', () {
      final recommender = _recommender(genres: {ExploreGenre.history});

      expect(recommender.queries(round: 1), const [
        BrowseQuery.subject('History', language: 'en', page: 1),
      ]);
    });
  });
}
