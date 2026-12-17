import 'dart:math';

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_colors.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_decor.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_shapes.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:material_ui/material_ui.dart';

class ChristmasSnowCap extends StatefulWidget {
  const new({super.key, this.restartKey, this.seed = 0, this.inset = 0});

  static const maxHeight = 8.0;
  static const room = 14.0;
  static const growSeconds = 40.0;
  static const puffSeconds = 0.7;

  final Object? restartKey;
  final int seed;
  final double inset;

  static double heightAt(double grown, {required bool calm}) {
    if (calm) return maxHeight;
    final progress = (grown / growSeconds).clamp(0.0, 1.0);
    return maxHeight * (1 - (1 - progress) * (1 - progress));
  }

  @override
  State<ChristmasSnowCap> createState() => _ChristmasSnowCapState();
}

class _ChristmasSnowCapState extends State<ChristmasSnowCap> {
  final _puffs = Particles(10, seed: 41);
  final _dot = Paint()..color = ChristmasColors.snow;
  double? _since;
  double _puffAt = double.negativeInfinity;
  double _puffHeight = 0;

  double get _now => ThemeClock.maybeOf(context)?.seconds.value ?? 0;

  @override
  void didUpdateWidget(ChristmasSnowCap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restartKey == widget.restartKey) return;
    final calm = ThemeClock.maybeOf(context)?.calm ?? true;
    if (calm) return;
    final now = _now;
    _puffHeight = ChristmasSnowCap.heightAt(now - (_since ?? now), calm: false);
    _puffAt = now;
    _since = now;
  }

  void _paint(Canvas canvas, Size size, double seconds, {required bool calm}) {
    final since = _since ??= seconds;
    final edge = Rect.fromLTRB(
      widget.inset,
      size.height,
      size.width - widget.inset,
      size.height,
    );
    ChristmasShapes.cap(
      canvas,
      edge,
      ChristmasSnowCap.heightAt(seconds - since, calm: calm),
      seed: widget.seed,
    );
    final puff = (seconds - _puffAt) / ChristmasSnowCap.puffSeconds;
    if (calm || puff < 0 || puff >= 1 || _puffHeight < 1) return;
    for (var i = 0; i < _puffs.count; i++) {
      final start = Offset(
        edge.left + _puffs.value(i, 0) * edge.width,
        edge.top - _puffs.value(i, 1) * _puffHeight,
      );
      final drift = Offset(
        (_puffs.value(i, 2) - 0.5) * 18,
        -6 * sin(pi * puff) + 22 * puff * puff,
      );
      _dot.color = ChristmasColors.snow.withValues(alpha: 0.9 * (1 - puff));
      canvas.drawCircle(
        start + drift * (0.6 + _puffs.value(i, 3)),
        between(1.2, 2.6, _puffs.value(i, 3)) * (1 - 0.4 * puff),
        _dot,
      );
    }
  }

  @override
  Widget build(BuildContext context) => ChristmasLayer(paint: _paint);
}
