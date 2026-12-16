import 'package:material_ui/material_ui.dart';

abstract final class SpineGhost {
  static const opacity = 0.45;
  static const outlineWidth = 1.5;
  static const dash = 4.0;
  static const gap = 3.0;
  static const outlineMinLightness = 0.25;
  static const outlineMaxLightness = 0.6;

  static Path dashed(Path outline) {
    final dashes = Path();
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += dash + gap) {
        dashes.addPath(metric.extractPath(at, at + dash), Offset.zero);
      }
    }
    return dashes;
  }
}

class SpineGhostScope extends InheritedWidget {
  const new({required this.ghost, required super.child, super.key});

  final double? ghost;

  static double? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpineGhostScope>()?.ghost;

  @override
  bool updateShouldNotify(SpineGhostScope oldWidget) =>
      ghost != oldWidget.ghost;
}
