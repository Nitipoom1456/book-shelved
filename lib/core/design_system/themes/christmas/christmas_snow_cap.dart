import 'dart:math';

import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_colors.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_decor.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_shapes.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:material_ui/material_ui.dart';

final class SnowCapTimeline {
  static const _unset = Object();

  final _puffs = Particles(10, seed: 41);
  final _dot = Paint();
  Object? _key = _unset;
  double _since = 0;
  double _puffAt = double.negativeInfinity;
  double _puffHeight = 0;

  void restart(Object? key, {required double now, required bool calm}) {
    if (identical(_key, _unset)) {
      _key = key;
      _since = now;
      return;
    }
    if (key == _key) return;
    _key = key;
    if (!calm) {
      _puffHeight = height(now, calm: false);
      _puffAt = now;
    }
    _since = now;
  }

  double height(double seconds, {required bool calm}) =>
      ChristmasSnowCap.heightAt(seconds - _since, calm: calm);

  void paint(
    Canvas canvas,
    Rect edge,
    double seconds, {
    required bool calm,
    required int seed,
  }) {
    ChristmasShapes.cap(canvas, edge, height(seconds, calm: calm), seed: seed);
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
}

class SnowCapScope extends InheritedWidget {
  const new({required this.timeline, required super.child, super.key});

  final SnowCapTimeline timeline;

  static SnowCapTimeline? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SnowCapScope>()?.timeline;

  @override
  bool updateShouldNotify(SnowCapScope oldWidget) =>
      oldWidget.timeline != timeline;
}

class ChristmasSnowCap extends StatefulWidget {
  const new({super.key, this.seed = 0, this.inset = 0});

  static const maxHeight = 8.0;
  static const room = 14.0;
  static const growSeconds = 40.0;
  static const puffSeconds = 0.7;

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
  final _timeline = SnowCapTimeline();

  void _paint(Canvas canvas, Size size, double seconds, {required bool calm}) {
    _timeline.paint(
      canvas,
      Rect.fromLTRB(
        widget.inset,
        size.height,
        size.width - widget.inset,
        size.height,
      ),
      seconds,
      calm: calm,
      seed: widget.seed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final time = ThemeClock.maybeOf(context);
    _timeline.restart(
      null,
      now: time?.seconds.value ?? 0,
      calm: time?.calm ?? true,
    );
    return ChristmasLayer(paint: _paint);
  }
}
