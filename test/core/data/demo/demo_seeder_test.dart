import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/demo/demo_library.dart';
import 'package:book_shelved/core/data/demo/demo_seeder.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftBookRepository books;
  late DemoSeeder seeder;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    books = DriftBookRepository(database);
    seeder = DemoSeeder(books);
  });

  tearDown(() => database.close());

  test('seeds the whole demo library into an empty library', () async {
    final seeded = await seeder.seedIfEmpty();

    expect(seeded, isTrue);
    expect(await books.countBooks(), demoLibrary.length);
  });

  test('puts demo books on the desk and leaves the rest unread', () async {
    await seeder.seedIfEmpty();

    final desk = await books.watchDesk().first;
    final pile = await books.watchPile(Pile.defaultId).first;
    expect(desk, hasLength(_count(BookStatus.reading)));
    expect(pile, hasLength(_count(BookStatus.dong)));
  });

  test('does nothing when the library already has books', () async {
    await books.addBook(const NewBook(title: 'Mine'));

    final seeded = await seeder.seedIfEmpty();

    expect(seeded, isFalse);
    expect(await books.countBooks(), 1);
  });

  test('seeds only once', () async {
    await seeder.seedIfEmpty();

    final seededAgain = await seeder.seedIfEmpty();

    expect(seededAgain, isFalse);
    expect(await books.countBooks(), demoLibrary.length);
  });

  group('demo library', () {
    final thai = RegExp('[\u0E00-\u0E7F]');

    test('has about 25 books', () {
      expect(demoLibrary.length, inInclusiveRange(20, 30));
    });

    test('mixes Thai and English titles', () {
      final titles = demoLibrary.map((entry) => entry.book.title);
      expect(titles.where(thai.hasMatch), hasLength(greaterThanOrEqualTo(5)));
      expect(
        titles.where((t) => !thai.hasMatch(t)),
        hasLength(greaterThanOrEqualTo(5)),
      );
    });

    test('mixes page counts, including an unknown one', () {
      final pages = demoLibrary.map((entry) => entry.book.pageCount);
      expect(pages.whereType<int>().toSet().length, greaterThanOrEqualTo(10));
      expect(
        pages.whereType<int>().reduce((a, b) => a < b ? a : b),
        lessThan(200),
      );
      expect(
        pages.whereType<int>().reduce((a, b) => a > b ? a : b),
        greaterThan(600),
      );
      expect(pages, contains(isNull));
    });

    test('gives every book a cover or a spine color', () {
      for (final entry in demoLibrary) {
        expect(
          entry.book.coverUrl != null || entry.book.spineColor != null,
          isTrue,
          reason: entry.book.title,
        );
      }
    });

    test('spreads unread purchases over years so the pile shows aging', () {
      final dates = [
        for (final entry in demoLibrary)
          if (entry.status == BookStatus.dong) entry.book.purchasedAt,
      ];
      final known = dates.whereType<DateTime>().toList()..sort();
      expect(known.last.difference(known.first).inDays, greaterThan(4 * 365));
      expect(dates, contains(isNull));
    });

    test('never puts more than the desk holds on the desk', () {
      expect(_count(BookStatus.reading), lessThanOrEqualTo(3));
    });
  });
}

int _count(BookStatus status) =>
    demoLibrary.where((entry) => entry.status == status).length;
