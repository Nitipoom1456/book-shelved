import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

enum _Mode { undecided, zoom, turn }

class TwoFingerGestureRecognizer extends OneSequenceGestureRecognizer {
  new({super.debugOwner});

  VoidCallback? onStart;
  ValueChanged<double>? onUpdate;
  VoidCallback? onEnd;
  VoidCallback? onTurnStart;
  ValueChanged<double>? onTurn;
  VoidCallback? onTurnEnd;

  final _positions = <int, Offset>{};
  bool _accepted = false;
  double? _startSpan;
  Offset _startCenter = Offset.zero;
  double _lastCenterX = 0;
  _Mode _mode = _Mode.undecided;

  @override
  String get debugDescription => 'two fingers';

  (Offset, Offset) get _pair {
    final [a, b, ...] = _positions.values.toList();
    return (a, b);
  }

  double get _span {
    final (a, b) = _pair;
    return (a - b).distance;
  }

  Offset get _center {
    final (a, b) = _pair;
    return (a + b) / 2;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _positions[event.pointer] = event.position;
    if (_accepted) {
      resolvePointer(event.pointer, GestureDisposition.accepted);
      _begin();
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
        _moved();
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

  void _moved() {
    final start = _startSpan;
    if (start == null || start <= 0 || _positions.length < 2) return;
    switch (_mode) {
      case _Mode.undecided:
        final shift = _center.dx - _startCenter.dx;
        if ((_span - start).abs() > kScaleSlop) {
          _mode = _Mode.zoom;
          invokeCallback('onStart', () => onStart?.call());
          invokeCallback('onUpdate', () => onUpdate?.call(_span / start));
        } else if (shift.abs() > kPanSlop) {
          _mode = _Mode.turn;
          _lastCenterX = _center.dx;
          invokeCallback('onTurnStart', () => onTurnStart?.call());
        }
      case _Mode.zoom:
        invokeCallback('onUpdate', () => onUpdate?.call(_span / start));
      case _Mode.turn:
        final x = _center.dx;
        final delta = x - _lastCenterX;
        _lastCenterX = x;
        invokeCallback('onTurn', () => onTurn?.call(delta));
    }
  }

  void _begin() {
    if (_positions.length < 2) return;
    if (_startSpan != null) _end();
    _startSpan = _span;
    _startCenter = _center;
    _mode = _Mode.undecided;
  }

  void _end() {
    final mode = _mode;
    _startSpan = null;
    _mode = _Mode.undecided;
    switch (mode) {
      case _Mode.zoom:
        invokeCallback('onEnd', () => onEnd?.call());
      case _Mode.turn:
        invokeCallback('onTurnEnd', () => onTurnEnd?.call());
      case _Mode.undecided:
    }
  }

  @override
  void acceptGesture(int pointer) {
    if (_startSpan == null) _begin();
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
