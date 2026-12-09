import 'package:material_ui/material_ui.dart';

enum GlassQuality { blur, solid }

class GlassQualityScope extends InheritedWidget {
  const new({required this.quality, required super.child, super.key});

  final GlassQuality quality;

  static GlassQuality of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<GlassQualityScope>()
          ?.quality ??
      GlassQuality.blur;

  @override
  bool updateShouldNotify(GlassQualityScope oldWidget) =>
      quality != oldWidget.quality;
}
