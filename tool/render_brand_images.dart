import 'dart:io';
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _density = 4;
const _android12Canvas = 288.0;
const _icon = 1024.0;
const double _iosMarkInset = 12 / BrandMark.viewBox;
const _adaptiveViewBox = 108.0;
const double _adaptiveMarkInset = 17.5 / _adaptiveViewBox;

const AppColors _brand = AppColors.light;

void main() {
  testWidgets('renders the native splash marks', (tester) async {
    await tester.runAsync(() async {
      const mark = AppSizes.splashMark * _density;
      await _render(
        'assets/splash/mark.png',
        canvas: mark,
        inset: 0,
        mark: _brand.brandOnCi,
      );
      await _render(
        'assets/splash/mark_android12.png',
        canvas: _android12Canvas * _density,
        inset: (_android12Canvas * _density - mark) / 2,
        mark: _brand.brandOnCi,
      );
    });
  });

  testWidgets('renders the app icons', (tester) async {
    await tester.runAsync(() async {
      const iosInset = _icon * _iosMarkInset;
      await _render(
        'assets/icon/ios.png',
        canvas: _icon,
        inset: iosInset,
        mark: _brand.brandOnCi,
        background: _brand.brandCi,
      );
      await _render(
        'assets/icon/ios_dark.png',
        canvas: _icon,
        inset: iosInset,
        mark: _brand.brandCi,
      );
      await _render(
        'assets/icon/ios_tinted.png',
        canvas: _icon,
        inset: iosInset,
        mark: Colors.white,
      );
      const adaptiveInset = _icon * _adaptiveMarkInset;
      await _render(
        'assets/icon/android_foreground.png',
        canvas: _icon,
        inset: adaptiveInset,
        mark: _brand.brandOnCi,
      );
      await _render(
        'assets/icon/android_monochrome.png',
        canvas: _icon,
        inset: adaptiveInset,
        mark: Colors.black,
      );
    });
  });

  testWidgets('renders the README wordmarks', (tester) async {
    await tester.runAsync(() async {
      for (final font in ['Fraunces', 'Anuphan']) {
        final bytes = File('assets/fonts/$font.ttf').readAsBytesSync();
        await (FontLoader(
          font,
        )..addFont(Future.syncValue(ByteData.sublistView(bytes)))).load();
      }
      await _renderWordmark('docs/images/wordmark_light.png', AppColors.light);
      await _renderWordmark('docs/images/wordmark_dark.png', AppColors.dark);
    });
  });
}

Future<void> _render(
  String path, {
  required double canvas,
  required double inset,
  required Color mark,
  Color? background,
}) async {
  final recorder = ui.PictureRecorder();
  final painter = Canvas(recorder);
  if (background != null) {
    painter.drawColor(background, BlendMode.src);
  }
  painter.translate(inset, inset);
  BrandMarkPainter(color: mark).paint(painter, Size.square(canvas - inset * 2));
  final image = await recorder.endRecording().toImage(
    canvas.round(),
    canvas.round(),
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

Future<void> _renderWordmark(String path, AppColors colors) async {
  const typography = AppTypography.standard;
  const spacing = AppSpacing.standard;
  final name = TextPainter(
    text: TextSpan(
      text: 'Gong Book\n',
      style: typography.heroNumber.copyWith(color: colors.textPrimary),
      children: [
        TextSpan(
          text: 'กองบุ๊ค',
          style: typography.displayTitle.copyWith(color: colors.textSecondary),
        ),
      ],
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final tile = Offset.zero & Size.square(name.height);
  final size = Size(
    tile.width + spacing.xl + name.width,
    name.height + spacing.sm,
  );
  final recorder = ui.PictureRecorder();
  final painter = Canvas(recorder)
    ..scale(_density.toDouble())
    ..drawRRect(
      RRect.fromRectAndRadius(tile, Radius.circular(AppRadii.standard.lg)),
      Paint()..color = colors.brandCi,
    );
  name.paint(painter, Offset(tile.width + spacing.xl, 0));
  painter.translate(tile.width * _iosMarkInset, tile.width * _iosMarkInset);
  BrandMarkPainter(color: colors.brandOnCi)
      .paint(painter, tile.size * (1 - _iosMarkInset * 2));
  final image = await recorder.endRecording().toImage(
    (size.width * _density).ceil(),
    (size.height * _density).ceil(),
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}
