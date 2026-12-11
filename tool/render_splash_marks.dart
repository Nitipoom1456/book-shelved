import 'dart:io';
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _density = 4;
const _android12Canvas = 288;

void main() {
  testWidgets('renders the native splash marks', (tester) async {
    await tester.runAsync(() async {
      const mark = AppSizes.splashMark * _density;
      await _render('assets/splash/mark.png', canvas: mark, mark: mark);
      await _render(
        'assets/splash/mark_android12.png',
        canvas: _android12Canvas * _density.toDouble(),
        mark: mark,
      );
    });
  });
}

Future<void> _render(
  String path, {
  required double canvas,
  required double mark,
}) async {
  final recorder = ui.PictureRecorder();
  final inset = (canvas - mark) / 2;
  final painter = Canvas(recorder)..translate(inset, inset);
  BrandMarkPainter(color: AppColors.light.brandOnCi)
      .paint(painter, Size.square(mark));
  final image = await recorder.endRecording().toImage(
    canvas.round(),
    canvas.round(),
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}
