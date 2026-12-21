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
    double? floorInset,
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
    double? floorInset,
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
    double? floorInset,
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
