import 'dart:async';
import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

class GongCover extends StatefulWidget {
  const new({required this.struck, required this.child, super.key});

  final bool struck;
  final Widget child;

  @override
  State<GongCover> createState() => _GongCoverState();
}

class _GongCoverState extends State<GongCover> with TickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);
  late final _swing = AnimationController.unbounded(vsync: this);
  late final _rings = AnimationController(
    vsync: this,
    duration:
        AppMotion.gongRing +
        AppMotion.gongRingStagger * (AppMotion.gongRings - 1),
  );

  @override
  void didUpdateWidget(GongCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.struck &&
        !oldWidget.struck &&
        !AppMotion.reduceMotion(context)) {
      unawaited(_strike());
    }
  }

  Future<void> _strike() async {
    const wobble = AppMotion.springWobble;
    _swing.animateWith(
      SpringSimulation(
        wobble,
        0,
        0,
        AppMotion.impulseForPeak(
          wobble,
          AppMotion.gongSwingDegrees * math.pi / 180,
        ),
      ),
    );
    _rings.forward(from: 0);
    await _scale.animateTo(
      AppMotion.gongStrikeScale,
      duration: AppMotion.gongStrike,
      curve: AppMotion.exitCurve,
    );
    if (!mounted) return;
    await _scale.animateWith(
      SpringSimulation(AppMotion.springBouncy, _scale.value, 1, 0),
    );
  }

  Interval _ring(int index) {
    final total = _rings.duration!.inMicroseconds;
    final start = (AppMotion.gongRingStagger * index).inMicroseconds;
    final end = start + AppMotion.gongRing.inMicroseconds;
    return Interval(start / total, end / total, curve: AppMotion.enterCurve);
  }

  @override
  void dispose() {
    _scale.dispose();
    _swing.dispose();
    _rings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).accentPickle;
    final radius = BorderRadius.circular(AppRadii.of(context).md);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        for (var index = 0; index < AppMotion.gongRings; index++)
          Positioned.fill(
            child: _Ring(
              rings: _rings,
              interval: _ring(index),
              color: color,
              radius: radius,
            ),
          ),
        AnimatedBuilder(
          animation: Listenable.merge([_scale, _swing]),
          builder: (context, child) => Transform.rotate(
            angle: _swing.value,
            alignment: Alignment.topCenter,
            child: Transform.scale(scale: _scale.value, child: child),
          ),
          child: widget.child,
        ),
      ],
    );
  }
}

class _Ring extends AnimatedWidget {
  const new({
    required Animation<double> rings,
    required this.interval,
    required this.color,
    required this.radius,
  }) : super(listenable: rings);

  final Interval interval;

  final Color color;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final t = interval.transform((listenable as Animation<double>).value);
    if (t == 0 || t == 1) return const SizedBox.shrink();
    return IgnorePointer(
      child: Opacity(
        opacity: AppMotion.gongRingOpacity * (1 - t),
        child: Transform.scale(
          scale: 1 + (AppMotion.gongRingScale - 1) * t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: color, width: AppSizes.gongRingStroke),
            ),
          ),
        ),
      ),
    );
  }
}
