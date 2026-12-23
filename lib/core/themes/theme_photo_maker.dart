import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/photos/photo_folder.dart';
import 'package:book_shelved/core/data/spine/dominant_color.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';

typedef MadeThemePhoto = ({ThemePhoto photo, Uint8List png});

abstract final class ThemePhotoMaker {
  static const maxSide = 480;
  static const blurSigma = 10.0;
  static const _veils = [0.0, 0.25, 0.5, 0.75, 0.9];

  static Future<MadeThemePhoto?> fromFile(String path) async {
    final file = File(path);
    try {
      return await make(await file.readAsBytes());
    } on Exception {
      return null;
    } finally {
      await file.delete().then<void>((_) {}, onError: (_) {});
    }
  }

  static Future<MadeThemePhoto> make(Uint8List source) async {
    final sharp = await _decode(source);
    final ui.Image soft;
    final Uint8List sharpPixels;
    try {
      sharpPixels = await _pixels(sharp);
      soft = await _blur(sharp);
    } finally {
      sharp.dispose();
    }
    try {
      final softPixels = await _pixels(soft);
      final png = await soft.toByteData(format: ui.ImageByteFormat.png);
      final (dominant, lightest) = await _read(sharpPixels, softPixels);
      return (
        photo: ThemePhoto(
          file: PhotoFolder.newName('png'),
          dominant: dominant,
          lightest: lightest,
        ),
        png: png!.buffer.asUint8List(),
      );
    } finally {
      soft.dispose();
    }
  }

  static Future<(int, List<int>)> _read(Uint8List sharp, Uint8List soft) =>
      Isolate.run(
        () =>
            (dominantColor(sharp) ?? dominantColor(soft)!, lightestTones(soft)),
      );

  static List<int> lightestTones(Uint8List rgba) =>
      {for (final veil in _veils) _lightestUnder(rgba, 1 - veil)}.toList();

  static int _lightestUnder(Uint8List rgba, double left) {
    final linear = [
      for (var value = 0; value < 256; value++) _linear(value / 255 * left),
    ];
    var best = -1.0;
    var at = 0;
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final light =
          0.2126 * linear[rgba[i]] +
          0.7152 * linear[rgba[i + 1]] +
          0.0722 * linear[rgba[i + 2]];
      if (light > best) {
        best = light;
        at = i;
      }
    }
    return 0xFF000000 | rgba[at] << 16 | rgba[at + 1] << 8 | rgba[at + 2];
  }

  static double _linear(double value) => value <= 0.03928
      ? value / 12.92
      : pow((value + 0.055) / 1.055, 2.4).toDouble();

  static Future<Uint8List> _pixels(ui.Image image) async =>
      (await image.toByteData())!.buffer.asUint8List();

  static Future<ui.Image> _decode(Uint8List source) async {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(source),
      getTargetSize: (width, height) {
        final scale = min(1, maxSide / max(width, height));
        return ui.TargetImageSize(
          width: max(1, (width * scale).round()),
          height: max(1, (height * scale).round()),
        );
      },
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static Future<ui.Image> _blur(ui.Image sharp) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..drawColor(const ui.Color(0xFF000000), ui.BlendMode.src)
      ..drawImage(
        sharp,
        ui.Offset.zero,
        ui.Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: blurSigma,
            sigmaY: blurSigma,
            tileMode: ui.TileMode.clamp,
          ),
      );
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(sharp.width, sharp.height);
    } finally {
      picture.dispose();
    }
  }
}
