import 'dart:math';
import 'dart:typed_data';

import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

abstract base class BackgroundPainter {
  const new();

  bool get moves => true;

  Future<void> prepare() async {}

  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  });

  List<Color> tones(AppColors colors);
}

final class PaperBackground extends BackgroundPainter {
  const new();

  @override
  bool get moves => false;

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  }) => canvas.drawColor(colors.bgCanvas, BlendMode.src);

  @override
  List<Color> tones(AppColors colors) => [colors.bgCanvas];
}

final class Particles {
  new(this.count, {required int seed}) : _values = Float32List(count * 4) {
    final random = Random(seed);
    for (var i = 0; i < _values.length; i++) {
      _values[i] = random.nextDouble();
    }
  }

  final int count;
  final Float32List _values;

  double value(int particle, int channel) => _values[particle * 4 + channel];
}

double wrap(double value) => value - value.floorToDouble();

double between(double from, double to, double t) => from + (to - from) * t;
