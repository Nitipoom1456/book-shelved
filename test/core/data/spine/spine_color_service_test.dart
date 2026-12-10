import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _coverPng({
  required Color main,
  required Color band,
  int width = 120,
  int height = 180,
}) async {
  final recorder = ui.PictureRecorder();
  final w = width.toDouble();
  final h = height.toDouble();
  Canvas(recorder)
    ..drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = main)
    ..drawRect(Rect.fromLTWH(0, h * 0.7, w, h * 0.3), Paint()..color = band);
  final image = await recorder.endRecording().toImage(width, height);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

void main() {
  late AppDatabase database;
  late DriftBookRepository books;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    books = DriftBookRepository(database);
  });

  tearDown(() => database.close());

  group('extractDominantColor', () {
    testWidgets('finds the main color of a cover', (tester) async {
      final color = await tester.runAsync(() async {
        final png = await _coverPng(
          main: const Color(0xFFC0623E),
          band: const Color(0xFFFBF8F3),
        );
        return await SpineColorService(books)
            .extractDominantColor(MemoryImage(png));
      });

      expect(color, 0xFFC0623E);
    });

    testWidgets('returns null when the cover cannot be decoded', (
      tester,
    ) async {
      final color = await tester.runAsync(
        () => SpineColorService(books)
            .extractDominantColor(MemoryImage(Uint8List.fromList([1, 2, 3]))),
      );

      expect(color, isNull);
    });
  });

  group('ensureSpineColor', () {
    testWidgets('extracts the color once and caches it on the book', (
      tester,
    ) async {
      final png = (await tester.runAsync(
        () => _coverPng(
          main: const Color(0xFF3F4A6B),
          band: const Color(0xFFD6A93F),
        ),
      ))!;
      final service = SpineColorService(
        books,
        coverImage: (_) => MemoryImage(png),
      );

      final result = (await tester.runAsync(() async {
        final book = await books.addBook(
          const NewBook(title: 'Dune', coverUrl: 'https://example.com/c.jpg'),
        );
        return await service.ensureSpineColor(book);
      }))!;

      expect(result.spineColor, 0xFF3F4A6B);
      final stored = await tester.runAsync(() => books.getBook(result.id));
      expect(stored!.spineColor, 0xFF3F4A6B);
    });

    testWidgets('keeps a color that is already cached', (tester) async {
      var resolved = 0;
      final service = SpineColorService(
        books,
        coverImage: (_) {
          resolved++;
          return null;
        },
      );

      final result = (await tester.runAsync(() async {
        final book = await books.addBook(
          const NewBook(title: 'Dune', spineColor: 0xFF8E5A7A),
        );
        return await service.ensureSpineColor(book);
      }))!;

      expect(result.spineColor, 0xFF8E5A7A);
      expect(resolved, 0);
    });

    testWidgets('leaves a book without a cover alone', (tester) async {
      final service = SpineColorService(books);

      final result = (await tester.runAsync(() async {
        final book = await books.addBook(const NewBook(title: 'Manual'));
        return await service.ensureSpineColor(book);
      }))!;

      expect(result.spineColor, isNull);
    });

    testWidgets('leaves the book alone when the cover fails to load', (
      tester,
    ) async {
      final service = SpineColorService(
        books,
        coverImage: (_) => MemoryImage(Uint8List.fromList([0, 1])),
      );

      final result = (await tester.runAsync(() async {
        final book = await books.addBook(
          const NewBook(title: 'Dune', coverUrl: 'https://example.com/404'),
        );
        return await service.ensureSpineColor(book);
      }))!;

      expect(result.spineColor, isNull);
    });

    testWidgets('tries again on a later call after a failed one', (
      tester,
    ) async {
      var resolved = 0;
      final service = SpineColorService(
        books,
        coverImage: (_) {
          resolved++;
          return MemoryImage(Uint8List.fromList([resolved, 0]));
        },
      );

      await tester.runAsync(() async {
        final book = await books.addBook(
          const NewBook(title: 'Dune', coverUrl: 'https://example.com/404'),
        );
        await service.ensureSpineColor(book);
        await service.ensureSpineColor(book);
      });

      expect(resolved, 2);
    });

    testWidgets('extracts only once when asked twice at the same time', (
      tester,
    ) async {
      final png = (await tester.runAsync(
        () => _coverPng(
          main: const Color(0xFF7FB39A),
          band: const Color(0xFF1C1A17),
        ),
      ))!;
      var resolved = 0;
      final service = SpineColorService(
        books,
        coverImage: (_) {
          resolved++;
          return MemoryImage(png);
        },
      );

      final results = (await tester.runAsync(() async {
        final book = await books.addBook(
          const NewBook(title: 'Dune', coverUrl: 'https://example.com/c.jpg'),
        );
        return await Future.wait([
          service.ensureSpineColor(book),
          service.ensureSpineColor(book),
        ]);
      }))!;

      expect(resolved, 1);
      expect(results.map((b) => b.spineColor), [0xFF7FB39A, 0xFF7FB39A]);
    });
  });

  group('coverImageOf', () {
    Book book({String? coverUrl, String? coverPath}) => Book(
      id: '1',
      title: 'Dune',
      authors: const [],
      status: BookStatus.dong,
      pileId: 'main',
      addedAt: DateTime.utc(2026),
      coverUrl: coverUrl,
      coverPath: coverPath,
    );

    test('prefers the local cover file', () {
      final image = coverImageOf(
        book(coverUrl: 'https://example.com/c.jpg', coverPath: '/covers/1.jpg'),
      );

      expect(image, isA<FileImage>());
    });

    test('uses the cover url when there is no file', () {
      final image = coverImageOf(book(coverUrl: 'https://example.com/c.jpg'));

      expect(image, isA<NetworkImage>());
      expect((image! as NetworkImage).url, 'https://example.com/c.jpg');
    });

    test('is null without a cover', () {
      expect(coverImageOf(book()), isNull);
    });
  });
}
