import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/themes/photo_background.dart';
import 'package:book_shelved/core/design_system/themes/readable_background.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/custom_theme_builder.dart';
import 'package:book_shelved/core/themes/theme_photo_maker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

Uint8List _picture(
  img.Color Function(int x, int y) color, {
  int width = 120,
  int height = 160,
}) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  for (final pixel in image) {
    final c = color(pixel.x, pixel.y);
    pixel.setRgba(c.r, c.g, c.b, c.a);
  }
  return img.encodePng(image);
}

img.Color _rgb(int r, int g, int b, [int a = 255]) =>
    img.ColorRgba8(r, g, b, a);

Future<Uint8List> _pixels(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  return (await image.toByteData())!.buffer.asUint8List();
}

void main() {
  final random = Random(3);
  final photos = {
    'nearly white': _picture((_, _) => _rgb(250, 250, 248)),
    'nearly black': _picture((_, _) => _rgb(6, 6, 8)),
    'black and white halves': _picture(
      (x, _) => x < 60 ? _rgb(0, 0, 0) : _rgb(255, 255, 255),
    ),
    'greyscale': _picture((_, y) => _rgb(y, y, y)),
    'red against grey': _picture(
      (x, _) => x < 60 ? _rgb(255, 0, 0) : _rgb(126, 126, 126),
    ),
    'confetti': _picture(
      (_, _) =>
          _rgb(random.nextInt(256), random.nextInt(256), random.nextInt(256)),
    ),
    'blue': _picture((_, _) => _rgb(30, 90, 200)),
    'transparent': _picture((_, _) => _rgb(0, 0, 0, 0)),
  };

  for (final MapEntry(key: name, value: source) in photos.entries) {
    testWidgets('text reads on every pixel of a $name photo', (tester) async {
      final (made, pixels) = (await tester.runAsync(() async {
        final made = await ThemePhotoMaker.make(source);
        return (made, await _pixels(made.png));
      }))!;
      final theme = CustomThemeBuilder((_) async => made.png)
          .build(CustomTheme(photo: made.photo));
      final colors = theme.palette!;
      final veil = (theme.background as ReadableBackground).veilFor(colors);

      expect(veil, lessThan(1));
      final grounds = {
        for (var i = 0; i < pixels.length; i += 4)
          Color.fromARGB(255, pixels[i], pixels[i + 1], pixels[i + 2]),
      };
      for (final ground in grounds) {
        final seen = Color.alphaBlend(
          colors.bgCanvas.withValues(alpha: veil),
          ground,
        );
        for (final under in [seen, Color.alphaBlend(colors.bgGlass, seen)]) {
          for (final text in [colors.textPrimary, colors.textSecondary]) {
            expect(
              contrastBetween(text, under),
              greaterThanOrEqualTo(ReadableBackground.minContrast),
            );
          }
        }
      }
    });
  }

  testWidgets('takes the main color, as spines do', (tester) async {
    final made = (await tester.runAsync(
      () => ThemePhotoMaker.make(photos['blue']!),
    ))!;

    expect(Color(made.photo.dominant), const Color(0xFF1E5AC8));
  });

  testWidgets('keeps only a small blurred picture', (tester) async {
    final image = (await tester.runAsync(() async {
      final made = await ThemePhotoMaker.make(
        _picture(
          (x, _) => x < 500 ? _rgb(0, 0, 0) : _rgb(255, 255, 255),
          width: 1000,
          height: 600,
        ),
      );
      final codec = await ui.instantiateImageCodec(made.png);
      final image = (await codec.getNextFrame()).image;
      return (
        size: Size(image.width.toDouble(), image.height.toDouble()),
        pixels: await _pixels(made.png),
      );
    }))!;
    expect(image.size, const Size(480, 288));
    int red(int x) => image.pixels[(100 * 480 + x) * 4];
    expect(red(0), lessThan(5));
    expect(red(240), inInclusiveRange(90, 165));
    expect(red(479), greaterThan(250));
  });

  testWidgets('clears the picked file, also when it is not a photo', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final folder = Directory.systemTemp.createTempSync('picked');
      addTearDown(() => folder.deleteSync(recursive: true));
      final good = File('${folder.path}/good.png')
        ..writeAsBytesSync(photos['blue']!);
      final bad = File('${folder.path}/bad.jpg')..writeAsStringSync('hello');

      expect(await ThemePhotoMaker.fromFile(good.path), isNotNull);
      expect(await ThemePhotoMaker.fromFile(bad.path), isNull);
      expect(await ThemePhotoMaker.fromFile('${folder.path}/none'), isNull);
      expect(folder.listSync(), isEmpty);
    });
  });

  testWidgets('a photo that is gone leaves the plain canvas', (tester) async {
    final background = PhotoBackground(
      () async => null,
      lightest: const [Colors.white],
    );
    await tester.runAsync(background.prepare);
    final theme = CustomThemeBuilder((_) async => null).build(
      const CustomTheme(
        photo: ThemePhoto(file: 'x', dominant: 0xFF1E5AC8, lightest: []),
      ),
    );
    final recorder = ui.PictureRecorder();
    background.paint(Canvas(recorder), const Size(4, 4), theme.palette!, 0);
    final pixels = (await tester.runAsync(() async {
      final image = await recorder.endRecording().toImage(4, 4);
      return (await image.toByteData())!.buffer.asUint8List();
    }))!;

    expect(
      Color.fromARGB(255, pixels[0], pixels[1], pixels[2]).toARGB32(),
      theme.palette!.bgCanvas.toARGB32(),
    );
  });
}
