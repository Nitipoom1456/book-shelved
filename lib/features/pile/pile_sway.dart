import 'dart:collection';
import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class PileSway extends ChangeNotifier {
  new({required TickerProvider vsync, Duration Function()? clock})
    : _controller = AnimationController.unbounded(vsync: vsync),
      _clock = clock ?? _frameTime {
    _controller
      ..addListener(_moved)
      ..addStatusListener(_settled);
  }

  static Duration _frameTime() =>
      SchedulerBinding.instance.currentFrameTimeStamp;

  static const _fullTiltLimit = 0.999;

  final AnimationController _controller;
  final Duration Function() _clock;
  final _history = ListQueue<({Duration at, double value})>();
  double _dragOffset = 0;
  int _origin = 0;

  double get value => _controller.value;

  bool get isMoving => _controller.isAnimating;

  void grab({required int row}) {
    _origin = row;
    final held = value.clamp(-_fullTiltLimit, _fullTiltLimit);
    _dragOffset = _atanh(held) * AppMotion.wobbleDragDistance;
  }

  void drag(double delta) {
    _dragOffset += delta;
    _springTo(
      _tanh(_dragOffset / AppMotion.wobbleDragDistance),
      AppMotion.springSnappy,
      _controller.velocity,
    );
  }

  void release(double velocity) {
    final impulse =
        (velocity / AppMotion.wobbleFullVelocity).clamp(-1.0, 1.0) *
        AppMotion.wobbleFlingImpulse;
    _springTo(0, AppMotion.springWobble, _controller.velocity + impulse);
  }

  void nudge({required int row, required double impulse}) {
    _origin = row;
    _springTo(0, AppMotion.springWobble, _controller.velocity + impulse);
  }

  double valueFor(int row) {
    if (_history.isEmpty) return _clamp(value);
    final rows = (row - _origin).abs();
    final lag = AppMotion.wobbleLagPerRow * rows;
    final delay = lag > AppMotion.wobbleMaxLag ? AppMotion.wobbleMaxLag : lag;
    return _clamp(_valueAt(_history.last.at - delay));
  }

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

  void _springTo(double target, SpringDescription spring, double velocity) {
    _controller.animateWith(
      SpringSimulation(spring, _controller.value, target, velocity),
    );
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

  static double _clamp(double value) => value.clamp(-1.0, 1.0);

  static double _tanh(double x) {
    final e = math.exp(-2 * x.abs());
    return x.sign * (1 - e) / (1 + e);
  }

  static double _atanh(double x) => 0.5 * math.log((1 + x) / (1 - x));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
