import 'package:book_shelved/core/design_system/themes/app_background.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class ThemeBackdrop extends StatelessWidget {
  const new({super.key, this.painter, this.still = false, this.safeTop = 0});

  final BackgroundPainter? painter;
  final bool still;
  final double safeTop;

  @override
  Widget build(BuildContext context) {
    final backdrop = _Backdrop(painter: painter, safeTop: safeTop);
    if (ThemeClock.maybeOf(context) != null) return backdrop;
    return ThemeClock(painter: painter, still: still, child: backdrop);
  }
}

class _Backdrop extends StatelessWidget {
  const new({required this.painter, required this.safeTop});

  final BackgroundPainter? painter;
  final double safeTop;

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
          time.ready,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  new(this.background, this.colors, this.seconds, this.safeTop, this.ready)
    : super(repaint: seconds);

  final BackgroundPainter background;
  final AppColors colors;
  final ValueListenable<double> seconds;
  final double safeTop;
  final int ready;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    background.paint(canvas, size, colors, seconds.value, safeTop: safeTop);
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.colors != colors ||
      oldDelegate.safeTop != safeTop ||
      oldDelegate.ready != ready;
}
