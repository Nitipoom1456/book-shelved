import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:material_ui/material_ui.dart';

class AppBackground extends ThemeExtension<AppBackground> {
  const new(this.painter);

  final BackgroundPainter painter;

  static BackgroundPainter of(BuildContext context) =>
      Theme.of(context).extension<AppBackground>()?.painter ??
      const PaperBackground();

  @override
  AppBackground copyWith({BackgroundPainter? painter}) =>
      AppBackground(painter ?? this.painter);

  @override
  AppBackground lerp(ThemeExtension<AppBackground>? other, double t) =>
      t < 0.5 || other is! AppBackground ? this : other;
}
