import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

class PinchGestureRecognizer extends OneSequenceGestureRecognizer {
  new({super.debugOwner});

  VoidCallback? onStart;
  ValueChanged<double>? onUpdate;
  VoidCallback? onEnd;

  final _positions = <int, Offset>{};
  bool _accepted = false;
  double? _startSpan;

  @override
  String get debugDescription => 'pinch';

  double get _span {
    final [a, b, ...] = _positions.values.toList();
    return (a - b).distance;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _positions[event.pointer] = event.position;
    if (_accepted) {
      resolvePointer(event.pointer, GestureDisposition.accepted);
      _start();
    } else if (_positions.length >= 2) {
      _accepted = true;
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void handleEvent(PointerEvent event) {
    switch (event) {
      case PointerMoveEvent() when _positions.containsKey(event.pointer):
        _positions[event.pointer] = event.position;
        final start = _startSpan;
        if (start != null && start > 0) {
          invokeCallback('onUpdate', () => onUpdate?.call(_span / start));
        }
      case PointerUpEvent() || PointerCancelEvent():
        _positions.remove(event.pointer);
        if (!_accepted) {
          resolvePointer(event.pointer, GestureDisposition.rejected);
        }
        if (_startSpan != null && _positions.length < 2) _end();
      default:
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  void _start() {
    if (_positions.length < 2) return;
    if (_startSpan != null) _end();
    _startSpan = _span;
    invokeCallback('onStart', () => onStart?.call());
  }

  void _end() {
    _startSpan = null;
    invokeCallback('onEnd', () => onEnd?.call());
  }

  @override
  void acceptGesture(int pointer) {
    if (_startSpan == null) _start();
  }

  @override
  void rejectGesture(int pointer) {
    _positions.remove(pointer);
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _positions.clear();
    _accepted = false;
    if (_startSpan != null) _end();
  }
}
