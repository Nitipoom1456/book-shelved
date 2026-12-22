import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_dealer.dart';
import 'package:book_shelved/features/explore/explore_recommender.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

ExploreRecommender _newcomer() => ExploreRecommender(
  library: const [],
  swipes: const [],
  genres: {ExploreGenre.history},
  now: DateTime.utc(2026, 12, 20),
);

List<CatalogBook> _books(int count) => [
  for (var i = 0; i < count; i++)
    CatalogBook(
      title: 'Book $i',
      authors: ['Author $i'],
      isbn: '978${i.toString().padLeft(10, '0')}',
      coverUrl: 'https://covers.example/$i.jpg',
    ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDependencies dependencies;
  late ExploreDealer dealer;

  setUp(() {
    dependencies = AppDependencies();
    dealer = ExploreDealer(dependencies.catalog, dependencies.explore);
  });

  test('deals what the catalog found and saves the first 20', () async {
    when(() => dependencies.catalog.browse(any()))
        .thenAnswer((_) async => _books(30));

    final deal = await dealer.deal(_newcomer());

    expect(deal.offline, isFalse);
    expect(deal.cards.first.reason, const GenreReason(ExploreGenre.history));
    expect(dependencies.explore.cards, hasLength(ExploreDealer.prefetched));
    verify(() => dependencies.catalog.browse(any())).called(1);
  });

  test('looks further when the first round finds little', () async {
    when(() => dependencies.catalog.browse(any()))
        .thenAnswer((_) async => _books(2));

    await dealer.deal(_newcomer());

    verify(() => dependencies.catalog.browse(any())).called(3);
  });

  test('a Thai book gets its genre only when its text says so', () async {
    const ghost = CatalogBook(
      title: 'อยากชวนเธอไปอำผี',
      authors: ['A'],
      isbn: '9780000000001',
      categories: ['Fiction'],
      language: 'th',
    );
    const detective = CatalogBook(
      title: 'หงส์ขาวกับค้างคาว',
      authors: ['B'],
      isbn: '9780000000002',
      categories: ['Fiction'],
      description: 'นายตำรวจได้รับหน้าที่สืบสวนคดี',
      language: 'th',
    );
    when(() => dependencies.catalog.browse(any())).thenAnswer(
      (call) async =>
          (call.positionalArguments.single as BrowseQuery).language == 'th'
          ? const [ghost, detective]
          : const [],
    );

    final deal = await dealer.deal(
      ExploreRecommender(
        library: const [],
        swipes: const [],
        genres: {ExploreGenre.mystery},
        preferThai: true,
        now: DateTime.utc(2026, 12, 20),
      ),
    );

    final reasons = {
      for (final card in deal.cards) card.book.title: card.reason,
    };
    expect(reasons[detective.title], const GenreReason(ExploreGenre.mystery));
    expect(reasons, isNot(contains(ghost.title)));
  });

  test('offline, a newcomer gets 12 cards from the starter list', () async {
    when(() => dependencies.catalog.browse(any()))
        .thenThrow(const CatalogException('offline'));

    final deal = await dealer.deal(_newcomer());

    expect(deal.offline, isTrue);
    expect(deal.cards, hasLength(ExploreDealer.offlineCards));
    expect(dependencies.explore.cards, isEmpty);
  });

  test('offline, saved cards come before the starter list', () async {
    when(() => dependencies.catalog.browse(any()))
        .thenAnswer((_) async => _books(3));
    await dealer.deal(_newcomer());
    when(() => dependencies.catalog.browse(any()))
        .thenThrow(const CatalogException('offline'));

    final deal = await dealer.deal(_newcomer());

    expect(
      deal.cards.take(3).map((card) => card.book.title),
      unorderedEquals(['Book 0', 'Book 1', 'Book 2']),
    );
  });

  test('every title of the starter list is dealt once', () async {
    final cards = (await dealer.deal(_newcomer())).cards;

    expect(cards, hasLength(52));
    expect({for (final card in cards) card.book.title}, hasLength(52));
    expect(cards.every((card) => card.book.authors.isNotEmpty), isTrue);
  });
}
