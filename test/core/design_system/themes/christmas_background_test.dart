import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _safeTops = {
  'iPhone with a Dynamic Island': 59.0,
  'iPhone with a notch': 47.0,
  'iPhone SE': 20.0,
  'Android with a punch-hole camera': 32.0,
  'Android without a cutout': 24.0,
};

final AppColors _christmas = AppTheme.christmas
    .data(Brightness.dark)
    .extension<AppColors>()!;

Future<ui.Image> _paint(
  double safeTop,
  double seconds, {
  AppColors? palette,
  double? floorInset,
}) {
  const size = Size(390, 844);
  final colors = palette ?? _christmas;
  final recorder = ui.PictureRecorder();
  AppTheme.christmas.background.paint(
    Canvas(recorder),
    size,
    colors,
    seconds,
    safeTop: safeTop,
    floorInset: floorInset,
  );
  return recorder.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
}

Future<double> _snowbankShare(ui.Image image, double y) async {
  final bytes = (await image.toByteData())!;
  final row = y.floor() * image.width;
  var snow = 0;
  for (var x = 0; x < image.width; x++) {
    final rgba = bytes.getUint32((row + x) * 4);
    if (rgba == 0xF7F9FCFF) snow++;
  }
  return snow / image.width;
}

Future<Set<int>> _colorsAbove(ui.Image image, double safeTop) async {
  final bytes = (await image.toByteData())!;
  final seen = <int>{};
  for (var y = 0; y < safeTop.floor(); y++) {
    for (var x = 0; x < image.width; x++) {
      seen.add(bytes.getUint32((y * image.width + x) * 4));
    }
  }
  return seen;
}

void main() {
  for (final MapEntry(key: device, value: safeTop) in _safeTops.entries) {
    testWidgets('nothing is painted in the safe area on an $device', (
      tester,
    ) async {
      final above = await tester.runAsync(() async {
        final seen = <int>{};
        for (final seconds in [0.0, 3.7, 11.2, 42.0]) {
          seen.addAll(
            await _colorsAbove(await _paint(safeTop, seconds), safeTop),
          );
        }
        return seen;
      });
      final clipped = await tester.runAsync(() => _paint(844, 0));
      final plain = await tester.runAsync(
        () => _colorsAbove(clipped!, safeTop),
      );

      expect(above, plain);
    });
  }

  testWidgets('repaints the sky when the palette changes mid-fade', (
    tester,
  ) async {
    final halfway = _christmas.lerp(AppColors.light, 0.5);
    final top = await tester.runAsync(() async {
      await _paint(0, 0);
      final image = await _paint(0, 0, palette: halfway);
      final bytes = (await image.toByteData())!;
      return [for (var i = 0; i < 3; i++) bytes.getUint8(i)];
    });
    final canvas = halfway.bgCanvas;

    expect(top![0], closeTo(canvas.r * 255, 1));
    expect(top[1], closeTo(canvas.g * 255, 1));
    expect(top[2], closeTo(canvas.b * 255, 1));
  });

  for (final floorInset in [110.0, 250.0]) {
    testWidgets('the snowbank meets a floor $floorInset px above the bottom', (
      tester,
    ) async {
      const height = 844.0;
      final shares = await tester.runAsync(() async {
        final image = await _paint(0, 0, floorInset: floorInset);
        return (
          below: await _snowbankShare(image, height - floorInset + 40),
          above: await _snowbankShare(image, height - floorInset - 40),
        );
      });

      expect(shares!.below, greaterThan(0.95));
      expect(shares.above, lessThan(0.1));
    });
  }
}
