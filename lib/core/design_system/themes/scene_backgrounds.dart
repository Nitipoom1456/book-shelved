import 'dart:math';
import 'dart:ui';

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_colors.dart';
import 'package:book_shelved/core/design_system/themes/snowfall.dart';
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

bool _isLight(AppColors colors) => colors.bgCanvas.computeLuminance() > 0.5;

List<Color> _glows(AppColors colors) => [
  for (final glow in const [_duskRose, _duskAmber, _duskTeal])
    if (_isLight(colors))
      HSLColor.fromColor(glow).withLightness(0.88).withAlpha(0.6).toColor()
    else
      glow,
];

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
        ..drawRect(rect, Paint()..shader = _still(rect, _glows(colors).first));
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
    for (final color in [colors.bgCanvas, ..._glows(colors)]) {
      floats([color.r, color.g, color.b, color.a]);
    }
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  Shader _still(Rect rect, Color glow) => RadialGradient(
    center: const Alignment(-0.4, -0.5),
    radius: 1.1,
    colors: [glow, glow.withValues(alpha: 0)],
  ).createShader(rect);

  @override
  List<Color> tones(AppColors colors) => [
    colors.bgCanvas,
    _glows(colors).fold(colors.bgCanvas, (under, glow) => _over(glow, under)),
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
    final light = _isLight(colors);
    final streak = light ? colors.textSecondary : _rainStreak;
    final strength = light ? 1.8 : 1.0;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: tones(colors),
        ).createShader(rect),
    );
    for (var i = 0; i < _drops.count; i++) {
      final length = between(14, 30, _drops.value(i, 2));
      final speed = between(0.35, 0.6, _drops.value(i, 1));
      final fall = wrap(_drops.value(i, 3) + seconds * speed);
      final y = fall * (size.height + length) - length;
      final x = _drops.value(i, 0) * size.width + y * 0.06;
      _stroke
        ..color = streak.withValues(
          alpha: between(0.06, 0.2, _drops.value(i, 1)) * strength,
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
  List<Color> tones(AppColors colors) => [
    colors.bgCanvas,
    if (_isLight(colors)) colors.borderSubtle else _rainWindowLow,
  ];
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
    final mote = _isLight(colors) ? colors.accentPrimary : _lampDust;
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
      _dot.color = mote.withValues(alpha: 0.15 + 0.3 * twinkle);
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

final class SnowBackground extends BackgroundPainter {
  new();

  final _snowfall = Snowfall();

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  }) {
    canvas.drawColor(colors.bgCanvas, BlendMode.src);
    _snowfall.paint(
      canvas,
      size,
      seconds,
      _isLight(colors)
          ? Color.lerp(colors.borderSubtle, colors.textTertiary, 0.3)!
          : ChristmasColors.snow,
    );
  }

  @override
  List<Color> tones(AppColors colors) => [colors.bgCanvas];
}
