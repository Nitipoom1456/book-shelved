import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/spine_photo.dart';

const _title = Color(0xFFFF0000);
const _foot = Color(0xFF0000FF);

Book _book({String? photo = 'photo.png'}) => Book(
  id: 'b',
  title: 'Dune',
  authors: const [],
  status: BookStatus.dong,
  pileId: 'main',
  addedAt: DateTime.utc(2026),
  spineColor: 0xFF00FF00,
  spinePhoto: photo,
);

Future<Color Function(Offset)> _painted(
  WidgetTester tester,
  BoundSpinePainter painter,
  Size size,
) async {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  final pixels = await tester.runAsync(() async {
    final image = await picture.toImage(size.width.ceil(), size.height.ceil());
    return (await image.toByteData())!;
  });
  Color colorAt(Offset at) {
    final i = (at.dy.floor() * size.width.ceil() + at.dx.floor()) * 4;
    final rgba = pixels!.getUint32(i);
    return Color((rgba >> 8) | (rgba & 0xff) << 24);
  }

  return colorAt;
}

Future<BoundSpinePainter> _pumped(
  WidgetTester tester,
  Book book,
  SpinePhotos photos, {
  double age = 0,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: SpinePhotoScope(
        photos: photos,
        child: Center(
          child: BookSpine(book: book, age: age),
        ),
      ),
    ),
  );
  await tester.pump();
  return tester
          .widget<CustomPaint>(
            find.descendant(
              of: find.byType(BookSpine),
              matching: find.byType(CustomPaint),
            ),
          )
          .painter!
      as BoundSpinePainter;
}

void main() {
  const size = Size(200, 40);

  testWidgets('the top of the photo is at the left end of the spine', (
    tester,
  ) async {
    final photo = spinePhoto(top: _title, bottom: _foot);
    final painter = await _pumped(
      tester,
      _book(),
      SpinePhotos((_) async => photo),
    );

    final at = await _painted(tester, painter, size);

    expect(at(const Offset(20, 20)), _title);
    expect(at(const Offset(170, 20)), _foot);
  });

  testWidgets('the page block stays over the end of the photo', (tester) async {
    final photo = spinePhoto(top: _title, bottom: _foot);
    final painter = await _pumped(
      tester,
      _book(),
      SpinePhotos((_) async => photo),
    );

    final at = await _painted(tester, painter, size);

    expect(
      at(Offset(size.width - SpineMetrics.pageBlockWidth / 2, 20)),
      painter.agedPageBlock,
    );
  });

  testWidgets('an old photo spine fades like a drawn one', (tester) async {
    final photo = spinePhoto(top: _title, bottom: _foot);
    final painter = await _pumped(
      tester,
      _book(),
      SpinePhotos((_) async => photo),
      age: 1,
    );

    final at = await _painted(tester, painter, size);

    expect(painter.dustSpecks, greaterThan(0));
    expect(at(const Offset(20, 38)), isNot(_title));
  });

  testWidgets('a book without a photo, or with one that is gone, is drawn', (
    tester,
  ) async {
    final photos = SpinePhotos((_) async => null);

    expect((await _pumped(tester, _book(photo: null), photos)).photo, isNull);
    expect((await _pumped(tester, _book(), photos)).photo, isNull);
  });

  testWidgets('each photo is read once', (tester) async {
    var reads = 0;
    final photos = SpinePhotos((_) async {
      reads++;
      return spinePhoto(top: _title, bottom: _foot);
    });

    await _pumped(tester, _book(), photos);
    await _pumped(tester, _book(), photos);

    expect(reads, 1);
  });
}
