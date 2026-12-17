import 'package:book_shelved/core/design_system/themes/app_background.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_background.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

typedef ChristmasPaint = void Function(
  Canvas canvas,
  Size size,
  double seconds, {
  required bool calm,
});

abstract final class ChristmasDecor {
  static bool on(BuildContext context) =>
      AppBackground.of(context) is ChristmasBackground;
}

class ChristmasLayer extends StatelessWidget {
  const new({required this.paint, super.key, this.size = Size.zero});

  static final ValueListenable<double> _stopped = ValueNotifier(0);

  final ChristmasPaint paint;
  final Size size;

  @override
  Widget build(BuildContext context) {
    if (!ChristmasDecor.on(context)) return SizedBox.fromSize(size: size);
    final time = ThemeClock.maybeOf(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: size,
          painter: _ChristmasPainter(
            paint,
            time?.seconds ?? _stopped,
            calm: time?.calm ?? true,
          ),
        ),
      ),
    );
  }
}

class _ChristmasPainter extends CustomPainter {
  new(this.draw, this.seconds, {required this.calm}) : super(repaint: seconds);

  final ChristmasPaint draw;
  final ValueListenable<double> seconds;
  final bool calm;

  @override
  void paint(Canvas canvas, Size size) =>
      draw(canvas, size, seconds.value, calm: calm);

  @override
  bool shouldRepaint(_ChristmasPainter oldDelegate) =>
      oldDelegate.draw != draw ||
      oldDelegate.calm != calm ||
      oldDelegate.seconds != seconds;
}
