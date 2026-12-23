import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

final class PhotoBackground extends BackgroundPainter {
  new(this._read, {required this.lightest});

  final Future<Uint8List?> Function() _read;
  final List<Color> lightest;

  Future<void>? _opening;
  ui.Image? _photo;

  @override
  bool get moves => false;

  @override
  Future<void> prepare() => _opening ??= _open();

  Future<void> _open() async {
    final bytes = await _read();
    if (bytes == null) return;
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      _photo = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  }) {
    canvas.drawColor(colors.bgCanvas, BlendMode.src);
    final photo = _photo;
    if (photo == null || size.isEmpty) return;
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: photo,
      fit: BoxFit.cover,
    );
  }

  @override
  List<Color> tones(AppColors colors) => [colors.bgCanvas, ...lightest];
}
