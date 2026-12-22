import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class PileZoom extends ChangeNotifier {
  double _scale = 1;
  double _fit = 1;
  double _room = 0;

  double get scale => _scale;

  double get fit => _fit;

  double get room => _room;

  bool get zoomed => _scale != 1;

  double get hidden =>
      _fit >= 1 ? 0 : clampDouble((1 - _scale) / (1 - _fit), 0, 1);

  set scale(double value) {
    if (value == _scale) return;
    _scale = value;
    notifyListeners();
  }

  set fit(double value) {
    if (value == _fit) return;
    _fit = value;
    notifyListeners();
  }

  set room(double value) {
    if (value == _room) return;
    _room = value;
    notifyListeners();
  }

  void reset() => scale = 1;
}

class PileZoomScope extends InheritedNotifier<PileZoom> {
  const new({required PileZoom zoom, required super.child, super.key})
    : super(notifier: zoom);

  static PileZoom? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PileZoomScope>()?.notifier;

  static PileZoom? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PileZoomScope>()?.notifier;
}
