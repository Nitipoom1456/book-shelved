import 'package:book_shelved/core/design_system/themes/app_background.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class ThemeBackdrop extends StatelessWidget {
  const new({
    super.key,
    this.painter,
    this.still = false,
    this.safeTop = 0,
    this.floorInset,
  });

  final BackgroundPainter? painter;
  final bool still;
  final double safeTop;
  final double? floorInset;

  @override
  Widget build(BuildContext context) {
    final backdrop = _Backdrop(
      painter: painter,
      safeTop: safeTop,
      floorInset: floorInset,
    );
    if (ThemeClock.maybeOf(context) != null) return backdrop;
    return ThemeClock(painter: painter, still: still, child: backdrop);
  }
}

class _Backdrop extends StatelessWidget {
  const new({
    required this.painter,
    required this.safeTop,
    required this.floorInset,
  });

  final BackgroundPainter? painter;
  final double safeTop;
  final double? floorInset;

  @override
  Widget build(BuildContext context) {
    final time = ThemeClock.maybeOf(context)!;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BackdropPainter(
          painter ?? AppBackground.of(context),
          AppColors.of(context),
          time.seconds,
          safeTop,
          floorInset,
          time.ready,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  new(
    this.background,
    this.colors,
    this.seconds,
    this.safeTop,
    this.floorInset,
    this.ready,
  ) : super(repaint: seconds);

  final BackgroundPainter background;
  final AppColors colors;
  final ValueListenable<double> seconds;
  final double safeTop;
  final double? floorInset;
  final int ready;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    background.paint(
      canvas,
      size,
      colors,
      seconds.value,
      safeTop: safeTop,
      floorInset: floorInset,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.colors != colors ||
      oldDelegate.safeTop != safeTop ||
      oldDelegate.floorInset != floorInset ||
      oldDelegate.ready != ready;
}
