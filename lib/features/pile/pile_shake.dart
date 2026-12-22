import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/motion/shake.dart';
import 'package:material_ui/material_ui.dart';

typedef ShakeEvent = ({double strength, bool hard});

class ShakeDetector {
  final _pulses = <_Pulse>[];
  bool _above = false;
  Duration? _cooldownUntil;
  Duration? _lightAfter;

  ShakeEvent? add(ShakeSample sample) {
    final at = sample.at;
    final magnitude = math.sqrt(
      sample.x * sample.x + sample.y * sample.y + sample.z * sample.z,
    );
    final above = magnitude >= AppMotion.shakeLightAcceleration;
    if (above && !_above) {
      _pulses.add(_Pulse(at, magnitude));
    } else if (above) {
      _pulses.lastOrNull?.reach(magnitude);
    }
    _above = above;
    _pulses.removeWhere((pulse) => at - pulse.at > AppMotion.shakeWindow);
    if (_before(at, _cooldownUntil)) return null;
    final hard = _pulses
        .where((pulse) => pulse.peak >= AppMotion.shakeHardAcceleration)
        .length;
    if (hard >= AppMotion.shakeHardPulses) {
      _pulses.clear();
      _cooldownUntil = at + AppMotion.shakeCooldown;
      return (strength: 1, hard: true);
    }
    if (_pulses.length < AppMotion.shakeLightPulses) return null;
    if (_before(at, _lightAfter)) return null;
    _lightAfter = at + AppMotion.shakeLightGap;
    final peak = _pulses.map((pulse) => pulse.peak).reduce(math.max);
    return (
      strength: (peak / AppMotion.shakeHardAcceleration).clamp(0.0, 1.0),
      hard: false,
    );
  }

  void reset() {
    _pulses.clear();
    _above = false;
    _cooldownUntil = null;
    _lightAfter = null;
  }

  static bool _before(Duration at, Duration? until) =>
      until != null && at < until;
}

class _Pulse {
  new(this.at, this.peak);

  final Duration at;
  double peak;

  void reach(double magnitude) => peak = math.max(peak, magnitude);
}

class PileShake extends ChangeNotifier {
  double _strength = 0;

  double get strength => _strength;

  void wobble(double strength) {
    _strength = strength;
    notifyListeners();
  }
}

class PileShakeScope extends InheritedWidget {
  const new({required this.shake, required super.child, super.key});

  final PileShake shake;

  static PileShake? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PileShakeScope>()?.shake;

  @override
  bool updateShouldNotify(PileShakeScope oldWidget) => shake != oldWidget.shake;
}
