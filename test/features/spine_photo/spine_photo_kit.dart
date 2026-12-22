import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/features/spine_photo/spine_camera.dart';
import 'package:book_shelved/features/spine_photo/spine_imaging.dart';
import 'package:book_shelved/features/spine_photo/spine_quad.dart';
import 'package:material_ui/material_ui.dart';

const photoSize = Size(1080, 1920);
const skewedSpine = SpineQuad(
  topLeft: Offset(452, 420),
  topRight: Offset(610, 432),
  bottomRight: Offset(640, 1500),
  bottomLeft: Offset(470, 1512),
);

class FakeSpineCamera implements SpineCamera {
  Exception? openError;
  Exception? shootError;
  Uint8List photo = Uint8List(0);
  int opened = 0;
  int closed = 0;

  @override
  Future<void> open() async {
    opened++;
    if (openError case final error?) throw error;
  }

  @override
  Widget preview(BuildContext context) => const Placeholder();

  @override
  Future<Uint8List> shoot() async {
    if (shootError case final error?) throw error;
    return photo;
  }

  @override
  Future<void> close() async => closed++;
}

ui.Image shelfPhoto({
  SpineQuad? spine = skewedSpine,
  Color cover = const Color(0xFF8E2F2F),
  Color table = const Color(0xFFD8CDB8),
  bool neighbours = false,
  double grain = 6,
  Size size = photoSize,
}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = table);
  final random = math.Random(7);
  void speckle(Rect area) {
    for (var i = 0; i < area.width * area.height / 220; i++) {
      final shade = (random.nextDouble() - 0.5) * 2 * grain;
      canvas.drawRect(
        Rect.fromLTWH(
          area.left + random.nextDouble() * area.width,
          area.top + random.nextDouble() * area.height,
          9,
          9,
        ),
        Paint()
          ..color = (shade > 0 ? Colors.white : Colors.black).withValues(
            alpha: shade.abs() / 255,
          ),
      );
    }
  }

  void book(SpineQuad quad, Color color) => canvas.drawPath(
    Path()..addPolygon(quad.corners, true),
    Paint()..color = color,
  );
  if (spine != null) {
    if (neighbours) {
      book(spine.map((c) => c.translate(-190, 60)), const Color(0xFF2F4F6E));
      book(spine.map((c) => c.translate(205, -50)), const Color(0xFF55703F));
    }
    book(spine, cover);
    for (final (at, height) in [(0.18, 46.0), (0.3, 90.0), (0.82, 40.0)]) {
      final middle = Offset.lerp(
        (spine.topLeft + spine.topRight) / 2,
        (spine.bottomLeft + spine.bottomRight) / 2,
        at,
      )!;
      canvas.drawRect(
        Rect.fromCenter(center: middle, width: 70, height: height),
        Paint()..color = const Color(0xFFF2E6C8),
      );
    }
  }
  speckle(Offset.zero & size);
  return recorder.endRecording().toImageSync(
    size.width.toInt(),
    size.height.toInt(),
  );
}

Future<Uint8List> pngOf(ui.Image image) => SpineImaging.png(image);
