import 'dart:collection';
import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

abstract class LaggedSpring extends ChangeNotifier {
  new({required TickerProvider vsync, Duration Function()? clock})
    : _controller = AnimationController.unbounded(vsync: vsync),
      _clock = clock ?? _frameTime {
    _controller
      ..addListener(_moved)
      ..addStatusListener(_settled);
  }

  static Duration _frameTime() {
    final scheduler = SchedulerBinding.instance;
    return scheduler.schedulerPhase == SchedulerPhase.idle
        ? scheduler.currentSystemFrameTimeStamp
        : scheduler.currentFrameTimeStamp;
  }

  static const fullLimit = 0.999;

  final AnimationController _controller;
  final Duration Function() _clock;
  final _history = ListQueue<({Duration at, double value})>();

  double get value => _controller.value;

  set value(double value) => _controller.value = value;

  bool get isMoving => _controller.isAnimating;

  double get velocity => _controller.velocity;

  double lagged(int rows) {
    if (_history.isEmpty) return clampUnit(value);
    final lag = AppMotion.wobbleLagPerRow * rows.abs();
    final delay = lag > AppMotion.wobbleMaxLag ? AppMotion.wobbleMaxLag : lag;
    return clampUnit(_valueAt(_history.last.at - delay));
  }

  void springTo(double target, SpringDescription spring, double velocity) {
    _controller.animateWith(
      SpringSimulation(spring, _controller.value, target, velocity),
    );
  }

  void jumpTo(double value) {
    if (value == this.value && !isMoving && _history.isEmpty) return;
    _controller.value = value;
    _history.clear();
    notifyListeners();
  }

  double _valueAt(Duration at) {
    var later = _history.last;
    for (final sample in _history.toList().reversed) {
      if (sample.at <= at) {
        final span = (later.at - sample.at).inMicroseconds;
        if (span == 0) return sample.value;
        final t = (at - sample.at).inMicroseconds / span;
        return sample.value + (later.value - sample.value) * t;
      }
      later = sample;
    }
    return _history.first.value;
  }

  void _moved() {
    final now = _clock();
    if (_history.isNotEmpty && _history.last.at == now) _history.removeLast();
    _history.add((at: now, value: _controller.value));
    while (_history.length > 2 &&
        now - _history.elementAt(1).at > AppMotion.wobbleMaxLag) {
      _history.removeFirst();
    }
    notifyListeners();
  }

  void _settled(AnimationStatus status) {
    if (status.isAnimating) return;
    _history.clear();
    notifyListeners();
  }

  static double clampUnit(double value) => value.clamp(-1.0, 1.0);

  static double tanh(double x) {
    final e = math.exp(-2 * x.abs());
    return x.sign * (1 - e) / (1 + e);
  }

  static double atanh(double x) => 0.5 * math.log((1 + x) / (1 - x));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
