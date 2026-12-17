import 'dart:math';
import 'dart:ui';

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

const _duskRose = Color(0x40C96A7A);
const _duskAmber = Color(0x33E0A35A);
const _duskTeal = Color(0x403E7F8C);
const _rainWindowLow = Color(0xFF1B262E);
const _rainStreak = Color(0xFFCFE0EA);
const _lampGlow = Color(0x38F2B66B);
const _lampDust = Color(0xFFF6D9A8);
const _snow = Color(0xFFF4F1EA);
const _lightsWire = Color(0xFF0A120E);
const _lights = [Color(0xFFE0553F), Color(0xFFF2C14E), Color(0xFF7FBF6A)];

Color _over(Color top, Color bottom) => Color.alphaBlend(top, bottom);

final class DuskBackground extends BackgroundPainter {
  new();

  static const asset = 'shaders/dusk.frag';
  static FragmentProgram? _program;

  FragmentShader? _shader;

  @override
  Future<void> prepare() async {
    _program ??= await FragmentProgram.fromAsset(asset);
  }

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
  }) {
    final rect = Offset.zero & size;
    final program = _program;
    if (program == null) {
      canvas
        ..drawColor(colors.bgCanvas, BlendMode.src)
        ..drawRect(rect, Paint()..shader = _still(rect));
      return;
    }
    final shader = _shader ??= program.fragmentShader();
    var i = 0;
    void floats(List<double> values) {
      for (final value in values) {
        shader.setFloat(i++, value);
      }
    }

    floats([size.width, size.height, seconds]);
    for (final color in [colors.bgCanvas, _duskRose, _duskAmber, _duskTeal]) {
      floats([color.r, color.g, color.b, color.a]);
    }
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  Shader _still(Rect rect) => RadialGradient(
    center: const Alignment(-0.4, -0.5),
    radius: 1.1,
    colors: [_duskRose, _duskRose.withValues(alpha: 0)],
  ).createShader(rect);

  @override
  List<Color> tones(AppColors colors) => [
    colors.bgCanvas,
    _over(_duskTeal, _over(_duskAmber, _over(_duskRose, colors.bgCanvas))),
  ];
}

final class RainBackground extends BackgroundPainter {
  new();

  final _drops = Particles(90, seed: 7);
  final _stroke = Paint()..strokeCap = StrokeCap.round;

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
  }) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.bgCanvas, _rainWindowLow],
        ).createShader(rect),
    );
    for (var i = 0; i < _drops.count; i++) {
      final length = between(14, 30, _drops.value(i, 2));
      final speed = between(0.35, 0.6, _drops.value(i, 1));
      final fall = wrap(_drops.value(i, 3) + seconds * speed);
      final y = fall * (size.height + length) - length;
      final x = _drops.value(i, 0) * size.width + y * 0.06;
      _stroke
        ..color = _rainStreak.withValues(
          alpha: between(0.06, 0.2, _drops.value(i, 1)),
        )
        ..strokeWidth = between(1, 1.6, _drops.value(i, 2));
      canvas.drawLine(
        Offset(x, y),
        Offset(x + length * 0.06, y + length),
        _stroke,
      );
    }
  }

  @override
  List<Color> tones(AppColors colors) => [colors.bgCanvas, _rainWindowLow];
}

final class CozyLibraryBackground extends BackgroundPainter {
  new();

  final _motes = Particles(40, seed: 11);
  final _dot = Paint();

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
  }) {
    final rect = Offset.zero & size;
    canvas
      ..drawColor(colors.bgCanvas, BlendMode.src)
      ..drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.7, -0.85),
            radius: 1.2,
            colors: [_lampGlow, _lampGlow.withValues(alpha: 0)],
          ).createShader(rect),
      );
    for (var i = 0; i < _motes.count; i++) {
      final phase = _motes.value(i, 1) * 2 * pi;
      final rise = between(0.01, 0.03, _motes.value(i, 3));
      final y = wrap(_motes.value(i, 2) - seconds * rise) * size.height;
      final x =
          _motes.value(i, 0) * size.width + sin(seconds * 0.3 + phase) * 12;
      final twinkle =
          0.5 +
          0.5 * sin(seconds * between(0.5, 1.2, _motes.value(i, 1)) + phase);
      _dot.color = _lampDust.withValues(alpha: 0.15 + 0.3 * twinkle);
      canvas.drawCircle(
        Offset(x, y),
        between(0.8, 2.2, _motes.value(i, 3)),
        _dot,
      );
    }
  }

  @override
  List<Color> tones(AppColors colors) => [
    colors.bgCanvas,
    _over(_lampGlow, colors.bgCanvas),
  ];
}

final class ChristmasBackground extends BackgroundPainter {
  new();

  final _flakes = Particles(110, seed: 25);
  final _dot = Paint();
  final _wire = Paint()
    ..color = _lightsWire
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  static const _bulbs = 9;
  static const _lightsDrop = 4.0;

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
  }) {
    canvas
      ..drawColor(colors.bgCanvas, BlendMode.src)
      ..save()
      ..clipRect(Rect.fromLTRB(0, safeTop, size.width, size.height));
    for (var i = 0; i < _flakes.count; i++) {
      final phase = _flakes.value(i, 2) * 2 * pi;
      final fall = between(0.03, 0.07, _flakes.value(i, 1));
      final y = wrap(_flakes.value(i, 2) + seconds * fall) * size.height;
      final sway = sin(
        seconds * between(0.4, 0.9, _flakes.value(i, 1)) + phase,
      );
      final x =
          _flakes.value(i, 0) * size.width +
          sway * between(6, 18, _flakes.value(i, 3));
      _dot.color = _snow.withValues(
        alpha: between(0.3, 0.8, _flakes.value(i, 1)),
      );
      canvas.drawCircle(
        Offset(x, y),
        between(1, 2.6, _flakes.value(i, 3)),
        _dot,
      );
    }
    _paintLights(canvas, size, seconds, safeTop + _lightsDrop);
    canvas.restore();
  }

  void _paintLights(Canvas canvas, Size size, double seconds, double top) {
    final sag = size.height * 0.05;
    Offset at(double t) => Offset(t * size.width, top + sag * sin(pi * t));
    final wire = Path()..moveTo(0, top);
    for (var step = 1; step <= 24; step++) {
      final point = at(step / 24);
      wire.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(wire, _wire);
    for (var i = 0; i < _bulbs; i++) {
      final center = at((i + 0.5) / _bulbs);
      final color = _lights[i % _lights.length];
      final twinkle = 0.6 + 0.4 * sin(seconds * 1.5 + i * 1.3);
      _dot.color = color.withValues(alpha: 0.25 * twinkle);
      canvas.drawCircle(center, size.width * 0.024, _dot);
      _dot.color = color.withValues(alpha: twinkle);
      canvas.drawCircle(center, size.width * 0.0075, _dot);
    }
  }

  @override
  List<Color> tones(AppColors colors) => [colors.bgCanvas];
}
