import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

abstract final class PhotoShrinker {
  static const maxSide = 800;
  static const targetBytes = 120000;
  static const qualities = [75, 60, 45, 30];

  static Future<Uint8List?> shrink(Uint8List photo) async {
    final ui.Image image;
    try {
      image = await _decode(photo);
    } on Exception {
      return null;
    }
    final ui.Image flat;
    try {
      flat = await _onWhite(image);
    } finally {
      image.dispose();
    }
    try {
      final pixels = (await flat.toByteData())!.buffer;
      return await _encodeInBackground(pixels, flat.width, flat.height);
    } finally {
      flat.dispose();
    }
  }

  static Future<ui.Image> _decode(Uint8List photo) async {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(photo),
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

  static Future<ui.Image> _onWhite(ui.Image image) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
      ..drawImage(image, ui.Offset.zero, ui.Paint());
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(image.width, image.height);
    } finally {
      picture.dispose();
    }
  }

  static Future<Uint8List> _encodeInBackground(
    ByteBuffer pixels,
    int width,
    int height,
  ) => Isolate.run(() => _encode(pixels, width, height));

  static Uint8List _encode(ByteBuffer pixels, int width, int height) {
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: pixels,
      numChannels: 4,
    );
    var smallest = Uint8List(0);
    for (final quality in qualities) {
      smallest = img.encodeJpg(
        image,
        quality: quality,
        chroma: img.JpegChroma.yuv420,
      );
      if (smallest.length <= targetBytes) break;
    }
    return smallest;
  }
}
