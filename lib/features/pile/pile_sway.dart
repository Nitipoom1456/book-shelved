import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/lagged_spring.dart';

class PileSway extends LaggedSpring {
  new({required super.vsync, super.clock});

  double _dragOffset = 0;
  int _origin = 0;

  void grab({required int row}) {
    _origin = row;
    final held = value.clamp(-LaggedSpring.fullLimit, LaggedSpring.fullLimit);
    _dragOffset = LaggedSpring.atanh(held) * AppMotion.wobbleDragDistance;
  }

  void drag(double delta) {
    _dragOffset += delta;
    springTo(
      LaggedSpring.tanh(_dragOffset / AppMotion.wobbleDragDistance),
      AppMotion.springSnappy,
      velocity,
    );
  }

  void release(double velocity) {
    final impulse =
        (velocity / AppMotion.wobbleFullVelocity).clamp(-1.0, 1.0) *
        AppMotion.wobbleFlingImpulse;
    springTo(0, AppMotion.springWobble, this.velocity + impulse);
  }

  void nudge({required int row, required double impulse}) {
    _origin = row;
    springTo(0, AppMotion.springWobble, velocity + impulse);
  }

  double valueFor(int row) => lagged(row - _origin);

  static double amplitudeFor(int row, int count) {
    if (count <= 1) return 1;
    final height = (count - row) / count;
    return AppMotion.wobbleBaseAmplitude +
        (1 - AppMotion.wobbleBaseAmplitude) * height;
  }

  SpineRestPose poseFor(
    SpineRestPose rest, {
    required int row,
    required int count,
  }) {
    final tilt = valueFor(row) * amplitudeFor(row, count);
    if (tilt == 0) return rest;
    return SpineRestPose(
      rotation:
          rest.rotation +
          tilt * AppMotion.wobbleMaxRotationDegrees * math.pi / 180,
      offsetX: rest.offsetX + tilt * AppMotion.wobbleMaxSway,
    );
  }
}
