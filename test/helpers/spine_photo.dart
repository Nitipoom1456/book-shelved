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

ui.Image titledSpine() {
  const size = Size(80, 800);
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, const Offset(80, 0), const [
          Color(0xFF6E1F23),
          Color(0xFF9A3034),
        ]),
    )
    ..drawRect(
      const Rect.fromLTWH(12, 60, 56, 260),
      Paint()..color = const Color(0xFFF2E6C8),
    )
    ..drawRect(
      const Rect.fromLTWH(28, 80, 24, 220),
      Paint()..color = const Color(0xFF6E1F23),
    )
    ..drawCircle(
      const Offset(40, 720),
      18,
      Paint()..color = const Color(0xFFF2E6C8),
    );
  return recorder.endRecording().toImageSync(80, 800);
}
