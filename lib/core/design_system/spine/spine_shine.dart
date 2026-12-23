import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/spine_finish_painter.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class SpineShine extends StatefulWidget {
  const new({required this.builder, super.key});

  final Widget Function(ValueListenable<double> shine) builder;

  static double? of(Matrix4 pose, Size size) {
    final center = MatrixUtils.transformPoint(pose, size.center(Offset.zero));
    final end = MatrixUtils.transformPoint(pose, size.centerRight(Offset.zero));
    final turns =
        (center.dx + center.dy) / AppMotion.foilShineTravel +
        (end - center).direction / (2 * math.pi) * AppMotion.foilShineLean +
        pose.entry(2, 0) * AppMotion.foilShineTurn;
    if (!turns.isFinite) return null;
    return 0.5 + AppMotion.foilShineReach * math.sin(turns * 2 * math.pi);
  }

  @override
  State<SpineShine> createState() => _SpineShineState();
}

class _SpineShineState extends State<SpineShine> {
  final ValueNotifier<double> _shine = ValueNotifier(
    SpineFinishes.foilRestingShine,
  );

  @override
  void initState() {
    super.initState();
    _followNextFrame();
  }

  void _followNextFrame() =>
      SchedulerBinding.instance.addPostFrameCallback(_follow);

  void _follow(Duration _) {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize) {
      if (SpineShine.of(box.getTransformTo(null), box.size) case final shine?) {
        _shine.value = shine;
      }
    }
    _followNextFrame();
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_shine);
}
