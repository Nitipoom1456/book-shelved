import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/features/home_widget/pile_picture.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/spine_photo.dart';

final _now = DateTime(2026, 12, 23);

List<Book> _pile(int count, {String? photo, int? color}) => [
  for (var i = 0; i < count; i++)
    Book(
      id: 'b$i',
      title: 'Book $i',
      authors: const [],
      status: BookStatus.dong,
      pileId: Pile.defaultId,
      addedAt: _now.subtract(Duration(days: i * 40)),
      pageCount: 140 + i * 97 % 500,
      spineColor: color ?? SpineColors.coverless[i % 6].toARGB32(),
      spinePhoto: photo,
    ),
];

PilePicture _picture(
  List<Book> books, {
  Map<String, SpineFinish> finishes = const {},
  Future<Uint8List?> Function(String)? readPhoto,
}) => PilePicture(
  topFirst: books,
  finishes: finishes,
  now: _now,
  readPhoto: readPhoto ?? (_) async => null,
);

void main() {
  Future<ui.Image> decode(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    return (await codec.getNextFrame()).image;
  }

  Future<List<bool>> inkedRows(Uint8List png) async {
    final image = await decode(png);
    final pixels = (await image.toByteData())!.buffer.asUint32List();
    return [
      for (var y = 0; y < image.height; y++)
        pixels
            .sublist(y * image.width, (y + 1) * image.width)
            .any((pixel) => pixel != 0),
    ];
  }

  for (final count in [1, 19, 50, 200]) {
    testWidgets('a pile of $count stands on the bottom edge', (tester) async {
      await tester.runAsync(() async {
        final png = await _picture(_pile(count)).png();
        final image = await decode(png);
        final rows = await inkedRows(png);

        expect((image.width, image.height), (480, 480));
        expect(rows.last, isTrue);
        expect(rows.first, isFalse);
      });
    });

    testWidgets('golden: a pile of $count', (tester) async {
      final image = await tester.runAsync(
        () async => await decode(
          await _picture(
            _pile(count),
            finishes: {Pile.defaultId: SpineFinish.leather},
          ).png(),
        ),
      );
      await expectLater(
        image,
        matchesGoldenFile('goldens/pile_picture_$count.png'),
      );
    }, skip: !Platform.isLinux);
  }

  testWidgets('a tall pile shows its newest books, not its bottom', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final tall = _pile(200);

      expect(
        await _picture(tall).png(),
        await _picture(tall.take(150).toList()).png(),
      );
    });
  });

  testWidgets('spine photos and finishes change the picture', (tester) async {
    await tester.runAsync(() async {
      final plain = await _picture(_pile(3)).png();
      final cloth = await _picture(
        _pile(3),
        finishes: {Pile.defaultId: SpineFinish.cloth},
      ).png();
      final photo = await titledSpine().toByteData(
        format: ui.ImageByteFormat.png,
      );
      final photographed = await _picture(
        _pile(3, photo: 'spine.png'),
        readPhoto: (_) async => photo!.buffer.asUint8List(),
      ).png();

      expect(cloth, isNot(plain));
      expect(photographed, isNot(plain));
    });
  });

  testWidgets('a white book has an edge', (tester) async {
    await tester.runAsync(() async {
      final image = await decode(
        await _picture(_pile(1, color: 0xFFFFFFFF)).png(),
      );
      final pixels = (await image.toByteData())!.buffer.asUint8List();
      final column = [
        for (var y = 0; y < image.height; y++)
          if (pixels[(y * image.width + image.width ~/ 2) * 4 + 3] == 255)
            pixels[(y * image.width + image.width ~/ 2) * 4],
      ];

      expect(column[column.length ~/ 2], 255);
      expect(column.take(4).reduce(math.min), lessThan(215));
    });
  });

  testWidgets('an unreadable spine photo still draws the book', (tester) async {
    await tester.runAsync(() async {
      expect(
        await _picture(
          _pile(3, photo: 'spine.png'),
          readPhoto: (_) async => Uint8List.fromList([1, 2, 3]),
        ).png(),
        await _picture(_pile(3)).png(),
      );
    });
  });
}
