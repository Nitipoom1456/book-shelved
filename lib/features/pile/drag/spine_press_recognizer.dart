import 'dart:async';

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

typedef SpineMoveCallback = void Function(Offset position, Offset velocity);

enum _Phase { idle, pressed, jiggled, lifted }

class SpinePressGestureRecognizer extends OneSequenceGestureRecognizer {
  new({super.debugOwner});

  VoidCallback? onTap;
  VoidCallback? onJiggle;
  ValueChanged<Offset>? onLift;
  SpineMoveCallback? onMove;
  ValueChanged<Offset>? onRelease;
  VoidCallback? onCancel;

  int? _pointer;
  Offset _origin = Offset.zero;
  Offset _position = Offset.zero;
  _Phase _phase = _Phase.idle;
  bool _won = false;
  bool _tapOnWin = false;
  VelocityTracker? _velocity;
  final List<Timer> _timers = [];

  @override
  String get debugDescription => 'spine press';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_pointer != null) return;
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    _origin = event.position;
    _position = event.position;
    _phase = _Phase.pressed;
    _velocity = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    _timers.addAll([
      Timer(AppMotion.pressJiggleDelay, _jiggle),
      Timer(AppMotion.pressLiftDelay, _lift),
    ]);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer == _pointer) {
      switch (event) {
        case PointerMoveEvent():
          _moved(event);
        case PointerUpEvent():
          _up();
        case PointerCancelEvent():
          _cancelled();
        default:
      }
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  void _moved(PointerMoveEvent event) {
    _position = event.position;
    _velocity?.addPosition(event.timeStamp, event.position);
    switch (_phase) {
      case _Phase.lifted:
        final velocity = _velocity!.getVelocity().pixelsPerSecond;
        invokeCallback('onMove', () => onMove?.call(event.position, velocity));
      case _Phase.pressed || _Phase.jiggled
          when (event.position - _origin).distance >
              computeHitSlop(event.kind, gestureSettings):
        _giveUp();
      case _Phase.idle || _Phase.pressed || _Phase.jiggled:
    }
  }

  void _up() {
    switch (_phase) {
      case _Phase.lifted:
        final velocity = _velocity!.getVelocity().pixelsPerSecond;
        _reset();
        invokeCallback('onRelease', () => onRelease?.call(velocity));
      case _Phase.pressed when _won:
        _reset();
        invokeCallback('onTap', () => onTap?.call());
      case _Phase.pressed:
        _stopTimers();
        _phase = _Phase.idle;
        _tapOnWin = true;
      case _Phase.jiggled:
        _giveUp();
      case _Phase.idle:
    }
  }

  void _cancelled() {
    final wasLifted = _phase == _Phase.lifted;
    _giveUp();
    if (wasLifted) invokeCallback('onCancel', () => onCancel?.call());
  }

  void _jiggle() {
    if (_phase != _Phase.pressed) return;
    _phase = _Phase.jiggled;
    invokeCallback('onJiggle', () => onJiggle?.call());
  }

  void _lift() {
    if (_phase != _Phase.pressed && _phase != _Phase.jiggled) return;
    _phase = _Phase.lifted;
    if (!_won) resolve(GestureDisposition.accepted);
    if (_phase != _Phase.lifted) return;
    invokeCallback('onLift', () => onLift?.call(_position));
  }

  void _giveUp() {
    final pointer = _pointer;
    if (!_won) resolve(GestureDisposition.rejected);
    if (pointer != null) stopTrackingPointer(pointer);
    _reset();
  }

  void _stopTimers() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _reset() {
    _stopTimers();
    _pointer = null;
    _phase = _Phase.idle;
    _won = false;
    _tapOnWin = false;
    _velocity = null;
  }

  @override
  void acceptGesture(int pointer) {
    if (pointer != _pointer) return;
    _won = true;
    if (!_tapOnWin) return;
    _reset();
    invokeCallback('onTap', () => onTap?.call());
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer != _pointer) return;
    stopTrackingPointer(pointer);
    _reset();
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }
}
