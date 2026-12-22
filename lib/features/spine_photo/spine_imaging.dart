import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/features/spine_photo/spine_detector.dart';
import 'package:book_shelved/features/spine_photo/spine_quad.dart';
import 'package:material_ui/material_ui.dart';

abstract final class SpineImaging {
  static const maxHeight = 800.0;
  static const searchMargin = 0.12;

  static Future<ui.Image> decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static Rect onPhoto(Rect guide, {required Size view, required Size photo}) {
    final scale = math.max(
      view.width / photo.width,
      view.height / photo.height,
    );
    return Rect.fromCenter(
      center:
          photo.center(Offset.zero) +
          (guide.center - view.center(Offset.zero)) / scale,
      width: guide.width / scale,
      height: guide.height / scale,
    ).intersect(Offset.zero & photo);
  }

  static Rect around(Rect guide, Size photo) => Rect.fromCenter(
    center: guide.center,
    width: guide.width + guide.height * searchMargin,
    height: guide.height * (1 + searchMargin),
  ).intersect(Offset.zero & photo);

  static Future<SpineQuad?> find(ui.Image photo, Rect guide) async {
    final area = around(guide, sizeOf(photo));
    const height = SpineDetector.workingHeight;
    final scale = area.height / height;
    final width = (area.width / scale).round();
    final small = await _draw(
      Size(width.toDouble(), height.toDouble()),
      (canvas, size) => canvas.drawImageRect(
        photo,
        area,
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      ),
    );
    final data = await small.toByteData();
    small.dispose();
    if (data == null) return null;
    final rgba = data.buffer.asUint8List();
    final quad = await SpineDetector.detect(rgba, width: width, height: height);
    return quad?.map((corner) => area.topLeft + corner * scale);
  }

  static Future<ui.Image> straighten(ui.Image photo, SpineQuad quad) => _draw(
    quad.fitted(maxHeight),
    (canvas, size) => canvas
      ..transform(quad.straightenTo(size).storage)
      ..drawImage(
        photo,
        Offset.zero,
        Paint()..filterQuality = FilterQuality.medium,
      ),
  );

  static Future<Uint8List> png(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  static Size sizeOf(ui.Image image) =>
      Size(image.width.toDouble(), image.height.toDouble());

  static Future<ui.Image> _draw(
    Size size,
    void Function(Canvas canvas, Size size) paint,
  ) async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), size);
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(size.width.toInt(), size.height.toInt());
    } finally {
      picture.dispose();
    }
  }
}
