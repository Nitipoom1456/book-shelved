import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';
import 'package:flutter_test/flutter_test.dart';

var _ids = 0;

Book wrappedBook({
  required DateTime added,
  BookStatus status = BookStatus.dong,
  String? title,
  List<String> authors = const [],
  DateTime? bought,
  DateTime? started,
  DateTime? finished,
  double? price,
  int? pages = 300,
  int? spineColor,
}) {
  final id = '${_ids++}';
  return Book(
    id: id,
    title: title ?? 'Book $id',
    authors: authors,
    status: status,
    pileId: 'main',
    addedAt: added,
    purchasedAt: bought,
    startedAt: started,
    finishedAt: finished,
    pricePaid: price,
    pageCount: pages,
    spineColor: spineColor,
  );
}

void main() {
  DateTime december() => DateTime(2026, 12, 22);

  WrappedStats stats(List<Book> books, {DateTime Function()? clock}) =>
      WrappedStats.of(2026, books, clock ?? december);

  T slide<T extends WrappedSlide>(WrappedStats stats) =>
      stats.slides.whereType<T>().single;

  test('a year with nothing added or finished is empty', () {
    final stats = WrappedStats.of(2026, [
      wrappedBook(added: DateTime(2025, 3)),
      wrappedBook(added: DateTime(2026, 2), status: BookStatus.wish),
    ], december);

    expect(stats.isEmpty, isTrue);
    expect(stats.slides, isEmpty);
  });

  test('the slides come in the board order', () {
    final stats = WrappedStats.of(2026, [
      wrappedBook(
        added: DateTime(2026),
        bought: DateTime(2026),
        price: 300,
        authors: ['A'],
      ),
      wrappedBook(
        added: DateTime(2026, 2),
        status: BookStatus.finished,
        authors: ['A'],
        started: DateTime(2026, 3),
        finished: DateTime(2026, 4),
      ),
      wrappedBook(
        added: DateTime(2026, 2),
        status: BookStatus.dnf,
        started: DateTime(2026, 3),
        finished: DateTime(2026, 5),
      ),
    ], december);

    expect(stats.slides.map((slide) => slide.runtimeType), [
      StillInPileSlide,
      MoneyInPileSlide,
      PriciestSlide,
      LongestReadSlide,
      LongestInPileSlide,
      TopAuthorSlide,
      GaveUpSlide,
      PileHeightSlide,
      FinishedVsAddedSlide,
    ]);
  });

  group('still in the pile', () {
    test('counts the pile and its known pages, oldest first', () {
      final old = wrappedBook(added: DateTime(2024, 6), pages: 400);
      final unknown = wrappedBook(added: DateTime(2026, 5), pages: null);
      final newer = wrappedBook(added: DateTime(2025, 8), pages: 200);

      expect(
        slide<StillInPileSlide>(stats([unknown, newer, old])),
        StillInPileSlide(books: 3, pages: 600, oldest: [old, newer, unknown]),
      );
    });

    test('shows at most six of the oldest spines', () {
      final books = [
        for (var day = 1; day <= 8; day++)
          wrappedBook(added: DateTime(2026, 1, day)),
      ];

      expect(slide<StillInPileSlide>(stats(books)).oldest, books.take(6));
    });

    test('a past year counts the pile on 31 December', () {
      final read = wrappedBook(
        added: DateTime(2025, 3),
        status: BookStatus.finished,
        started: DateTime(2026, 2),
        finished: DateTime(2026, 3),
      );
      final stats = WrappedStats.of(2025, [read], december);

      expect(slide<StillInPileSlide>(stats).books, 1);
      expect(slide<FinishedVsAddedSlide>(stats).finished, 0);
    });

    test('is skipped when the pile is empty', () {
      final stats = WrappedStats.of(2026, [
        wrappedBook(
          added: DateTime(2026, 2),
          status: BookStatus.finished,
          started: DateTime(2026, 3),
          finished: DateTime(2026, 4),
        ),
      ], december);

      expect(stats.slides.whereType<StillInPileSlide>(), isEmpty);
      expect(stats.slides.whereType<LongestInPileSlide>(), isEmpty);
      expect(stats.slides.whereType<PileHeightSlide>(), isEmpty);
    });
  });

  group('money in the pile', () {
    test('sums the prices it knows and finds the oldest receipt', () {
      final stats = WrappedStats.of(2026, [
        wrappedBook(
          added: DateTime(2026),
          bought: DateTime(2024, 6, 3),
          price: 350,
        ),
        wrappedBook(added: DateTime(2026, 2), price: 100.5),
        wrappedBook(added: DateTime(2026, 3)),
        wrappedBook(
          added: DateTime(2026, 2),
          status: BookStatus.reading,
          started: DateTime(2026, 4),
          price: 999,
        ),
      ], december);

      expect(
        slide<MoneyInPileSlide>(stats),
        MoneyInPileSlide(
          baht: 450.5,
          paidBooks: 2,
          oldestReceipt: DateTime(2024, 6, 3),
        ),
      );
    });

    test('is skipped when no book in the pile has a price', () {
      expect(
        stats([wrappedBook(added: DateTime(2026))]).slides
            .whereType<MoneyInPileSlide>(),
        isEmpty,
      );
    });
  });

  group('priciest', () {
    test('is the dearest book bought this year, whatever it is now', () {
      final dear = wrappedBook(
        added: DateTime(2026, 3),
        bought: DateTime(2026, 3),
        price: 1250,
        status: BookStatus.finished,
        started: DateTime(2026, 4),
        finished: DateTime(2026, 5),
      );
      final lastYear = wrappedBook(
        added: DateTime(2025, 3),
        bought: DateTime(2025, 3),
        price: 5000,
      );

      expect(slide<PriciestSlide>(stats([dear, lastYear])).book, dear);
    });

    test('on a tie, the one bought first wins', () {
      final first = wrappedBook(
        added: DateTime(2026, 3),
        bought: DateTime(2026, 3),
        price: 500,
      );
      final second = wrappedBook(
        added: DateTime(2026, 4),
        bought: DateTime(2026, 4),
        price: 500,
      );

      expect(slide<PriciestSlide>(stats([second, first])).book, first);
    });

    test('counts the days it has waited', () {
      final waiting = wrappedBook(
        added: DateTime(2026, 3),
        bought: DateTime(2026, 3),
        price: 500,
      );

      expect(slide<PriciestSlide>(stats([waiting])).daysInPile, 296);
    });
  });

  group('longest read', () {
    test('counts calendar days from start to finish', () {
      final kitchen = wrappedBook(
        added: DateTime(2026),
        status: BookStatus.finished,
        started: DateTime(2026, 10, 2, 22),
        finished: DateTime(2026, 12, 5, 7),
        pages: 152,
      );

      final read = slide<LongestReadSlide>(stats([kitchen]));
      expect(read.days, 64);
      expect(read.pagesPerDay, closeTo(2.375, 0.001));
    });

    test('a book read in a day counts as one day', () {
      final quick = wrappedBook(
        added: DateTime(2026),
        status: BookStatus.finished,
        started: DateTime(2026, 6, 1, 9),
        finished: DateTime(2026, 6, 1, 21),
        pages: null,
      );

      final read = slide<LongestReadSlide>(stats([quick]));
      expect(read.days, 1);
      expect(read.pagesPerDay, isNull);
    });

    test('on a tie, the one finished first wins', () {
      final first = wrappedBook(
        added: DateTime(2026),
        status: BookStatus.finished,
        started: DateTime(2026, 2),
        finished: DateTime(2026, 2, 11),
      );
      final second = wrappedBook(
        added: DateTime(2026),
        status: BookStatus.finished,
        started: DateTime(2026, 5),
        finished: DateTime(2026, 5, 11),
      );

      expect(slide<LongestReadSlide>(stats([second, first])).book, first);
    });

    test('leaves out books given up on', () {
      final given = wrappedBook(
        added: DateTime(2026),
        status: BookStatus.dnf,
        started: DateTime(2026, 2),
        finished: DateTime(2026, 9),
      );

      expect(stats([given]).slides.whereType<LongestReadSlide>(), isEmpty);
    });
  });

  test('longest in the pile counts days since it became dong', () {
    final old = wrappedBook(
      added: DateTime(2026),
      bought: DateTime(2024, 6, 3),
    );

    expect(
      slide<LongestInPileSlide>(stats([old])),
      LongestInPileSlide(book: old, days: 932),
    );
  });

  group('top author', () {
    Book finishedBy(List<String> authors) => wrappedBook(
      added: DateTime(2026),
      status: BookStatus.finished,
      authors: authors,
      started: DateTime(2026, 2),
      finished: DateTime(2026, 3),
    );

    test('is the author with the most finished books', () {
      expect(
        slide<TopAuthorSlide>(
          stats([
            finishedBy(['Kazuo Ishiguro']),
            finishedBy(['Kazuo Ishiguro', 'Someone']),
            finishedBy(['Someone Else']),
          ]),
        ),
        const TopAuthorSlide(authors: ['Kazuo Ishiguro'], books: 2),
      );
    });

    test('keeps every author in a tie', () {
      expect(
        slide<TopAuthorSlide>(
          stats([
            finishedBy(['B']),
            finishedBy(['A']),
            finishedBy(['C']),
          ]),
        ),
        const TopAuthorSlide(authors: ['A', 'B', 'C'], books: 1),
      );
    });

    test('is skipped without authors', () {
      expect(
        stats([
          finishedBy(const [' ']),
        ]).slides.whereType<TopAuthorSlide>(),
        isEmpty,
      );
    });
  });

  group('gave up', () {
    test('lists this year’s gave-ups in the order they happened', () {
      final later = wrappedBook(
        added: DateTime(2026),
        title: 'A Little Life',
        status: BookStatus.dnf,
        started: DateTime(2026, 2),
        finished: DateTime(2026, 8),
      );
      final earlier = wrappedBook(
        added: DateTime(2026),
        title: 'Thinking, Fast and Slow',
        status: BookStatus.dnf,
        started: DateTime(2026, 2),
        finished: DateTime(2026, 4),
      );

      expect(slide<GaveUpSlide>(stats([later, earlier])).titles, [
        'Thinking, Fast and Slow',
        'A Little Life',
      ]);
    });

    test('is skipped at zero', () {
      expect(
        stats([wrappedBook(added: DateTime(2026))]).slides
            .whereType<GaveUpSlide>(),
        isEmpty,
      );
    });
  });

  group('pile height', () {
    test('stacks every book in the pile', () {
      expect(
        slide<PileHeightSlide>(
          stats([
            wrappedBook(added: DateTime(2026)),
            wrappedBook(added: DateTime(2026, 2)),
          ]),
        ).centimeters,
        PileHeight.bookCentimeters(300) * 2,
      );
    });

    test('compares with the nearest thing', () {
      expect(HeightComparison.nearest(46), HeightComparison.cat);
      expect(HeightComparison.nearest(107), HeightComparison.cat);
      expect(HeightComparison.nearest(108), HeightComparison.you);
      expect(HeightComparison.nearest(190), HeightComparison.door);
      expect(HeightComparison.nearest(2000), HeightComparison.giraffe);
    });
  });

  group('finished vs added', () {
    test('leaves wishes out', () {
      final stats = WrappedStats.of(2026, [
        wrappedBook(added: DateTime(2026)),
        wrappedBook(added: DateTime(2026)),
        wrappedBook(added: DateTime(2026, 2), status: BookStatus.wish),
        wrappedBook(
          added: DateTime(2025),
          status: BookStatus.finished,
          started: DateTime(2026),
          finished: DateTime(2026, 2),
        ),
      ], december);

      expect(
        slide<FinishedVsAddedSlide>(stats),
        const FinishedVsAddedSlide(finished: 1, added: 2),
      );
    });

    test('a book bought after it was added joins on the bought date', () {
      final stats = WrappedStats.of(2026, [
        wrappedBook(added: DateTime(2025, 11), bought: DateTime(2026, 1, 3)),
      ], december);

      expect(slide<FinishedVsAddedSlide>(stats).added, 1);
    });

    test('stops at now and starts on 1 January, local time', () {
      final stats = WrappedStats.of(2026, [
        wrappedBook(added: DateTime(2025, 12, 31, 23, 59)),
        wrappedBook(added: DateTime(2026)),
        wrappedBook(added: DateTime(2026, 12, 22, 9)),
      ], () => DateTime(2026, 12, 22, 8));

      expect(slide<FinishedVsAddedSlide>(stats).added, 1);
    });
  });

  test('takes up to four cover colours from the year’s books', () {
    final stats = WrappedStats.of(2026, [
      for (final color in [1, 2, 2, 3, 4, 5])
        wrappedBook(added: DateTime(2026), spineColor: color),
      wrappedBook(added: DateTime(2025), spineColor: 9),
    ], december);

    expect(stats.coverColors, [1, 2, 3, 4]);
  });

  test('years lists past years with data, newest first', () {
    final books = [
      wrappedBook(added: DateTime(2024, 3)),
      wrappedBook(
        added: DateTime(2024, 5),
        status: BookStatus.finished,
        started: DateTime(2026),
        finished: DateTime(2026, 2),
      ),
      wrappedBook(added: DateTime(2027)),
      wrappedBook(added: DateTime(2025), status: BookStatus.wish),
    ];

    expect(WrappedStats.years(books, december), const [
      WrappedYear(year: 2026, finished: 1, added: 0),
      WrappedYear(year: 2024, finished: 0, added: 2),
    ]);
  });

  group('re-reads', () {
    Book reread({
      BookStatus status = BookStatus.dong,
      DateTime? started,
      DateTime? finished,
      DateTime? firstFinished,
      DateTime? returned,
    }) => Book(
      id: 'again',
      title: 'Again',
      authors: const ['A'],
      status: status,
      pileId: 'main',
      addedAt: DateTime(2025, 2),
      startedAt: started,
      finishedAt: finished,
      pageCount: 300,
      pastReads: [
        BookRead(
          startedAt: DateTime(2025, 3),
          finishedAt: firstFinished ?? DateTime(2025, 4),
          returnedAt: returned ?? DateTime(2026, 5),
        ),
      ],
    );

    test('a year keeps its finished book after it goes back to the pile', () {
      final before = Book(
        id: 'again',
        title: 'Again',
        authors: const ['A'],
        status: BookStatus.finished,
        pileId: 'main',
        addedAt: DateTime(2025, 2),
        startedAt: DateTime(2025, 3),
        finishedAt: DateTime(2025, 4),
        pageCount: 300,
      );
      List<Object?> shape(Book book) => [
        for (final slide in WrappedStats.of(2025, [book], december).slides)
          switch (slide) {
            LongestReadSlide(:final days, :final finishedAt) => (
              days,
              finishedAt,
            ),
            FinishedVsAddedSlide() || TopAuthorSlide() => slide,
            _ => slide.runtimeType,
          },
      ];

      expect(shape(reread()), shape(before));
      expect(
        shape(
          reread(
            status: BookStatus.finished,
            started: DateTime(2026, 6),
            finished: DateTime(2026, 7),
          ),
        ),
        shape(before),
      );
    });

    test('two finishes in one year count twice, the author once', () {
      final result = stats([
        reread(
          status: BookStatus.finished,
          firstFinished: DateTime(2026, 2),
          returned: DateTime(2026, 3),
          started: DateTime(2026, 6),
          finished: DateTime(2026, 7),
        ),
      ]);

      expect(slide<FinishedVsAddedSlide>(result).finished, 2);
      expect(slide<TopAuthorSlide>(result).books, 1);
    });

    test('back in the pile it waits from the day it came back', () {
      expect(
        slide<LongestInPileSlide>(
          stats([
            reread(
              firstFinished: DateTime(2026, 2),
              returned: DateTime(2026, 12),
            ),
          ]),
        ).days,
        21,
      );
    });
  });
}
