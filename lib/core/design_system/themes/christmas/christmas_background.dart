import 'dart:math';
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_colors.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_shapes.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

final class ChristmasBackground extends BackgroundPainter {
  new();

  static const designWidth = 390.0;
  static const snowbankHeight = 116.0;
  static const _bulbCount = 15;
  static const _swags = 3;
  static const _lightsDrop = 4.0;
  static const _floorInBank = 14.0;

  final _flakes = Particles(110, seed: 25);
  final _bokeh = Particles(9, seed: 31);
  final _dot = Paint();
  final _wire = Paint()
    ..color = ChristmasColors.wire
    ..style = PaintingStyle.stroke;

  (Size, Color, double?)? _cachedFor;
  ui.Picture? _back;
  ui.Picture? _front;

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  }) {
    if ((size, colors.bgCanvas, floorInset) != _cachedFor) {
      _record(size, colors, floorInset);
    }
    canvas
      ..drawPicture(_back!)
      ..save()
      ..clipRect(Rect.fromLTRB(0, safeTop, size.width, size.height));
    _paintSnow(canvas, size, seconds);
    canvas.drawPicture(_front!);
    _paintLights(canvas, size, seconds, safeTop + _lightsDrop * _unit(size));
    canvas.restore();
  }

  double _unit(Size size) => size.width / designWidth;

  void _record(Size size, AppColors colors, double? floorInset) {
    _back?.dispose();
    _front?.dispose();
    _cachedFor = (size, colors.bgCanvas, floorInset);
    final back = ui.PictureRecorder();
    _paintSky(Canvas(back), size, colors);
    _back = back.endRecording();
    final front = ui.PictureRecorder();
    _paintGround(Canvas(front), size, floorInset);
    _front = front.endRecording();
  }

  void _paintSky(Canvas canvas, Size size, AppColors colors) {
    canvas
      ..drawColor(colors.bgCanvas, BlendMode.src)
      ..save()
      ..translate(size.width / 2, size.height * 0.78)
      ..scale(size.width * 1.2, size.height * 0.75)
      ..drawRect(
        const Rect.fromLTRB(-2, -2, 2, 2),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            1,
            [
              ChristmasColors.skyCentre,
              ChristmasColors.skyMiddle,
              ChristmasColors.skyLow,
              colors.bgCanvas,
            ],
            [0, 0.38, 0.58, 1],
          ),
      )
      ..restore();
    final unit = _unit(size);
    for (var i = 0; i < _bokeh.count; i++) {
      final center = Offset(
        _bokeh.value(i, 0) * size.width,
        between(0.25, 0.85, _bokeh.value(i, 1)) * size.height,
      );
      final radius = between(22, 55, _bokeh.value(i, 2)) * unit;
      final tone = _bokeh.value(i, 3) < 0.6
          ? ChristmasColors.bokehWarm
          : ChristmasColors.bokehRose;
      final alpha = between(0.11, 0.2, _bokeh.value(i, 3));
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(center, radius, [
            tone.withValues(alpha: alpha),
            tone.withValues(alpha: 0),
          ]),
      );
    }
  }

  void _paintGround(Canvas canvas, Size size, double? floorInset) {
    final unit = _unit(size);
    final floor = size.height;
    final top = floorInset == null
        ? floor - snowbankHeight * unit
        : floor - floorInset - _floorInBank * unit;
    ChristmasShapes.snowflake(
      canvas,
      Offset(27 * unit, top - 23 * unit),
      66 * unit,
      angle: 12 * pi / 180,
      opacity: 0.9,
    );
    ChristmasShapes.snowflake(
      canvas,
      Offset(size.width - 26 * unit, top + 4 * unit),
      56 * unit,
      angle: -8 * pi / 180,
      opacity: 0.85,
    );
    double x(double design) => design * size.width / designWidth;
    double y(double design) => top + design * unit;
    Path ridge() => Path()
      ..moveTo(0, y(22))
      ..quadraticBezierTo(x(40), y(4), x(92), y(16))
      ..quadraticBezierTo(x(150), y(30), x(200), y(12))
      ..quadraticBezierTo(x(262), y(-4), x(318), y(14))
      ..quadraticBezierTo(x(360), y(26), size.width, y(10));
    final bank = ridge()
      ..lineTo(size.width, floor)
      ..lineTo(0, floor)
      ..close();
    final shade = Path()
      ..moveTo(0, y(40))
      ..quadraticBezierTo(x(70), y(26), x(140), y(38))
      ..quadraticBezierTo(x(220), y(50), x(300), y(34))
      ..quadraticBezierTo(x(350), y(26), size.width, y(36));
    canvas
      ..drawPath(bank, Paint()..color = ChristmasColors.snowbank)
      ..drawPath(
        shade,
        Paint()
          ..color = ChristmasColors.snowShade
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * unit,
      )
      ..drawPath(
        ridge(),
        Paint()
          ..color = ChristmasColors.snow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * unit,
      );
  }

  void _paintSnow(Canvas canvas, Size size, double seconds) {
    final unit = _unit(size);
    for (var i = 0; i < _flakes.count; i++) {
      final kind = _flakes.value(i, 3);
      final phase = _flakes.value(i, 2) * 2 * pi;
      final fall = between(0.05, 0.09, _flakes.value(i, 1));
      final y = wrap(_flakes.value(i, 2) + seconds * fall) * size.height;
      final sway = sin(
        seconds * between(0.4, 0.9, _flakes.value(i, 1)) + phase,
      );
      final center = Offset(
        _flakes.value(i, 0) * size.width + sway * between(6, 18, kind) * unit,
        y,
      );
      if (kind > 0.86) {
        final radius = between(3, 4, kind) * unit;
        _dot.color = ChristmasColors.snow.withValues(alpha: 0.22);
        canvas.drawCircle(center, radius * 1.7, _dot);
        _dot.color = ChristmasColors.snow.withValues(alpha: 0.6);
        canvas.drawCircle(center, radius, _dot);
      } else {
        final radius = (kind > 0.55 ? 2.4 : 1.5) * unit;
        _dot.color = ChristmasColors.snow.withValues(
          alpha: between(0.75, 0.95, _flakes.value(i, 1)),
        );
        canvas.drawCircle(center, radius, _dot);
      }
    }
  }

  void _paintLights(Canvas canvas, Size size, double seconds, double top) {
    final unit = _unit(size);
    final sag = 13 * unit;
    Offset at(double t) =>
        Offset(t * size.width, top + sag * sin(pi * wrap(t * _swags)));
    final wire = Path()..moveTo(0, top);
    for (var step = 1; step <= 60; step++) {
      final point = at(step / 60);
      wire.lineTo(point.dx, point.dy);
    }
    _wire.strokeWidth = 1.4 * unit;
    canvas.drawPath(wire, _wire);
    for (var i = 0; i < _bulbCount; i++) {
      final t = (i + 0.5) / _bulbCount;
      ChristmasShapes.bulb(
        canvas,
        at(t).translate(0, 8 * unit),
        ChristmasColors.bulbs[i % ChristmasColors.bulbs.length],
        unit: unit,
        glow: ChristmasShapes.twinkle(seconds, i * 0.37),
      );
    }
  }

  @override
  List<Color> tones(AppColors colors) => [
    colors.bgCanvas,
    ChristmasColors.skyCentre,
  ];
}
