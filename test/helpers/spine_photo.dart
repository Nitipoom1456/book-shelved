import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

ui.Image spinePhoto({
  required Color top,
  required Color bottom,
  Size size = const Size(40, 200),
}) {
  final recorder = ui.PictureRecorder();
  final half = size.height / 2;
  Canvas(recorder)
    ..drawRect(Rect.fromLTWH(0, 0, size.width, half), Paint()..color = top)
    ..drawRect(
      Rect.fromLTWH(0, half, size.width, half),
      Paint()..color = bottom,
    );
  return recorder.endRecording().toImageSync(
    size.width.toInt(),
    size.height.toInt(),
  );
}
