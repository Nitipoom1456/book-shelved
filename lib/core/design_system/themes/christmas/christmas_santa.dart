import 'dart:math';

import 'package:book_shelved/core/design_system/themes/christmas/christmas_colors.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_decor.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

class ChristmasSanta extends StatefulWidget {
  const new({required this.label, super.key, this.onTap});

  static const size = Size(84, 68);
  static const edge = 58.0;
  static const double _fromRight = 136 / 358;
  static const _hatRight = 78.0;
  static const headTarget = Rect.fromLTWH(20, 14, 44, 44);
  static const loopSeconds = 5.0;
  static const pullUp = 8.0;
  static const waveSeconds = 0.9;

  final String label;
  final VoidCallback? onTap;

  static double fromRight(double deskWidth) =>
      max(_fromRight * deskWidth, AppSizes.glassIconButton + _hatRight);

  static double liftAt(double seconds) {
    final t = (seconds % loopSeconds) / loopSeconds;
    double eased(Curve curve, double from) =>
        curve.transform(((t - from) / 0.1).clamp(0, 1));
    return switch (t) {
      < 0.7 => 0,
      < 0.8 => pullUp * eased(Curves.easeOut, 0.7),
      < 0.9 => pullUp - 5 * eased(Curves.easeInOut, 0.8),
      _ => 3 * (1 - eased(Curves.easeIn, 0.9)),
    };
  }

  @override
  State<ChristmasSanta> createState() => _ChristmasSantaState();
}

class _ChristmasSantaState extends State<ChristmasSanta> {
  double _waveAt = double.negativeInfinity;

  void _tapped() {
    _waveAt = ThemeClock.maybeOf(context)?.seconds.value ?? 0;
    widget.onTap?.call();
  }

  void _paint(Canvas canvas, Size size, double seconds, {required bool calm}) {
    final lift = calm ? 0.0 : ChristmasSanta.liftAt(seconds);
    final wave = calm
        ? 0.0
        : ((seconds - _waveAt) / ChristmasSanta.waveSeconds).clamp(0.0, 1.0);
    _SantaShapes.paint(canvas, lift: lift, wave: wave >= 1 ? 0 : wave);
  }

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: ChristmasSanta.size,
    child: Stack(
      children: [
        Positioned.fill(child: ChristmasLayer(paint: _paint)),
        Positioned.fromRect(
          rect: ChristmasSanta.headTarget,
          child: Semantics(
            label: widget.label,
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _tapped,
            ),
          ),
        ),
      ],
    ),
  );
}

abstract final class _SantaShapes {
  static final _fill = Paint();

  static void paint(
    Canvas canvas, {
    required double lift,
    required double wave,
  }) {
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          -20,
          -40,
          ChristmasSanta.size.width + 20,
          ChristmasSanta.edge,
        ),
      )
      ..translate(0, -lift);
    _figure(canvas);
    canvas
      ..restore()
      ..save()
      ..translate(0, -lift);
    _mitten(canvas, const Offset(10, 50), wave: 0);
    _mitten(canvas, const Offset(58, 50), wave: wave);
    canvas.restore();
  }

  static void _shape(Canvas canvas, Path path, Color color) {
    _fill.color = color;
    canvas.drawPath(path, _fill);
  }

  static void _circle(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    _fill.color = color;
    canvas.drawCircle(center, radius, _fill);
  }

  static void _figure(Canvas canvas) {
    _shape(
      canvas,
      Path()
        ..moveTo(18, 60)
        ..quadraticBezierTo(42, 50, 66, 60)
        ..lineTo(70, 92)
        ..lineTo(14, 92)
        ..close(),
      ChristmasColors.santaRed,
    );
    _circle(canvas, const Offset(42, 38), 17, ChristmasColors.santaSkin);
    _shape(
      canvas,
      Path()
        ..moveTo(24, 40)
        ..quadraticBezierTo(26, 66, 42, 68)
        ..quadraticBezierTo(58, 66, 60, 40)
        ..quadraticBezierTo(52, 50, 42, 50)
        ..quadraticBezierTo(32, 50, 24, 40)
        ..close(),
      ChristmasColors.snow,
    );
    _shape(
      canvas,
      Path()
        ..moveTo(33, 49)
        ..quadraticBezierTo(42, 44, 51, 49)
        ..quadraticBezierTo(46, 53, 42, 51)
        ..quadraticBezierTo(38, 53, 33, 49)
        ..close(),
      ChristmasColors.santaBeardShade,
    );
    _circle(canvas, const Offset(35.5, 36), 2.2, ChristmasColors.wire);
    _circle(canvas, const Offset(48.5, 36), 2.2, ChristmasColors.wire);
    _circle(
      canvas,
      const Offset(31, 42),
      3.4,
      ChristmasColors.santaCheek.withValues(alpha: 0.75),
    );
    _circle(
      canvas,
      const Offset(53, 42),
      3.4,
      ChristmasColors.santaCheek.withValues(alpha: 0.75),
    );
    _circle(canvas, const Offset(42, 42), 3, ChristmasColors.santaNose);
    _shape(
      canvas,
      Path()
        ..moveTo(22, 28)
        ..quadraticBezierTo(30, 4, 52, 6)
        ..quadraticBezierTo(66, 8, 72, 20)
        ..lineTo(62, 26)
        ..quadraticBezierTo(56, 16, 46, 16)
        ..quadraticBezierTo(30, 16, 24, 28)
        ..close(),
      ChristmasColors.santaRed,
    );
    _fill.color = ChristmasColors.snow;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(21, 23, 42, 8),
        const Radius.circular(4),
      ),
      _fill,
    );
    _circle(canvas, const Offset(72, 20), 5.5, ChristmasColors.snow);
  }

  static void _mitten(Canvas canvas, Offset at, {required double wave}) {
    canvas.save();
    if (wave > 0) {
      final raise = sin(pi * wave);
      canvas
        ..translate(at.dx + 8, at.dy + 10)
        ..translate(0, -14 * raise)
        ..rotate(0.35 * raise * sin(4 * pi * wave))
        ..translate(-at.dx - 8, -at.dy - 10);
    }
    _fill.color = ChristmasColors.snow;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(at.dx, at.dy, 16, 7),
        const Radius.circular(3),
      ),
      _fill,
    );
    _shape(
      canvas,
      Path()
        ..moveTo(at.dx, at.dy + 6)
        ..quadraticBezierTo(at.dx - 2, at.dy + 16, at.dx + 4, at.dy + 18)
        ..lineTo(at.dx + 14, at.dy + 18)
        ..quadraticBezierTo(at.dx + 18, at.dy + 14, at.dx + 16, at.dy + 6)
        ..close(),
      ChristmasColors.santaMitten,
    );
    canvas.restore();
  }
}
