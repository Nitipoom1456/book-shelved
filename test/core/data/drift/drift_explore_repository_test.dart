import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_explore_repository.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _dune = CatalogBook(
  title: 'Dune',
  googleBooksId: 'vol1',
  authors: ['Frank Herbert'],
  isbn: '9780441172719',
  coverUrl: 'https://covers.example/dune.jpg',
  categories: ['Fiction'],
  description: 'Sand.',
  publishedYear: 1965,
  language: 'en',
  pageCount: 412,
);

void main() {
  late AppDatabase database;
  late DriftExploreRepository repository;
  var now = DateTime.utc(2026, 12, 20, 9);

  setUp(() {
    now = DateTime.utc(2026, 12, 20, 9);
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftExploreRepository(database, now: () => now);
  });

  tearDown(() => database.close());

  test('records swipes oldest first, with the ISBN as the key', () async {
    final first = await repository.record(
      _dune,
      SwipeDirection.skip,
      reason: 'rated',
    );
    now = now.add(const Duration(minutes: 1));
    final second = await repository.record(
      const CatalogBook(title: 'สี่แผ่นดิน'),
      SwipeDirection.want,
    );

    expect(first.bookKey, '9780441172719');
    expect(first.at, DateTime.utc(2026, 12, 20, 9));
    expect(first.reason, 'rated');
    expect(second.bookKey, 'สี่แผ่นดิน');
    expect(await repository.swipes(), [first, second]);
  });

  test('a swipe taken back is gone', () async {
    final swipe = await repository.record(_dune, SwipeDirection.want);

    await repository.takeBack(swipe.id);

    expect(await repository.swipes(), isEmpty);
  });

  test('remembers the picked genres', () async {
    expect(await repository.genres(), isEmpty);

    await repository.saveGenres({ExploreGenre.fantasy, ExploreGenre.history});

    expect(await repository.genres(), {
      ExploreGenre.fantasy,
      ExploreGenre.history,
    });
  });

  test('saved cards come back whole and list their covers', () async {
    expect(await repository.savedCards(), isEmpty);

    await repository.saveCards(const [_dune, CatalogBook(title: 'No cover')]);

    expect(await repository.savedCards(), const [
      _dune,
      CatalogBook(title: 'No cover'),
    ]);
    expect(await repository.watchSavedCovers().first, {_dune.coverUrl});
  });
}
