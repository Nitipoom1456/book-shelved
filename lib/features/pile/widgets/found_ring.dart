import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

class FoundRing extends StatefulWidget {
  const new({required this.onFaded, super.key});

  final VoidCallback onFaded;

  @override
  State<FoundRing> createState() => _FoundRingState();
}

class _FoundRingState extends State<FoundRing>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: AppMotion.foundRing,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    _time.forward().then((_) => widget.onFaded()).ignore();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  static double _glow(double t) =>
      (1 + math.cos(2 * math.pi * AppMotion.foundRingPulses * t)) / 2;

  @override
  Widget build(BuildContext context) {
    final ring = DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(
          color: AppColors.of(context).accentPickle,
          width: AppSizes.foundRing,
        ),
        borderRadius: BorderRadius.circular(AppRadii.of(context).xs),
      ),
    );
    return Positioned(
      left: -AppSizes.foundRing,
      top: -AppSizes.foundRing,
      right: -AppSizes.foundRing,
      bottom: 0,
      child: IgnorePointer(
        child: AppMotion.reduceMotion(context)
            ? ring
            : AnimatedBuilder(
                animation: _time,
                builder: (_, child) =>
                    Opacity(opacity: _glow(_time.value), child: child),
                child: ring,
              ),
      ),
    );
  }
}
