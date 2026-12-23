import 'package:book_shelved/core/design_system/themes/readable_background.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('every photo color gives a palette that reads', () {
    for (var hue = 0.0; hue < 360; hue += 15) {
      for (final saturation in [0.0, 0.05, 0.2, 0.5, 1.0]) {
        for (final lightness in [0.02, 0.3, 0.6, 0.98]) {
          for (final shift in [-90.0, 0.0, 45.0, 90.0]) {
            final photo = HSLColor.fromAHSL(1, hue, saturation, lightness);
            final colors = AppColors.fromPhoto(
              photo.toColor(),
              accentShift: shift,
            );
            for (final (text, ground) in [
              (colors.textPrimary, colors.bgCanvas),
              (colors.textPrimary, colors.bgSurface),
              (colors.textSecondary, colors.bgCanvas),
              (colors.textSecondary, colors.bgSurface),
              (colors.accentPrimary, colors.bgCanvas),
              (colors.accentPrimary, colors.bgSurface),
              (colors.textOnAccent, colors.accentPrimary),
            ]) {
              expect(
                contrastBetween(text, ground),
                greaterThanOrEqualTo(4.5),
                reason: '$photo shifted $shift: $text on $ground',
              );
            }
          }
        }
      }
    }
  });

  test('the palette keeps the hue of the photo', () {
    final colors = AppColors.fromPhoto(const Color(0xFF2B6CB0));

    for (final color in [colors.bgCanvas, colors.accentPrimary]) {
      expect(HSLColor.fromColor(color).hue, closeTo(211, 6));
    }
  });

  test('a grey photo keeps the app’s own accent, not a red one', () {
    for (final grey in const [
      Color(0xFF808080),
      Color(0xFF000000),
      Color(0xFFFFFFFF),
      Color(0xFF0A0808),
    ]) {
      final colors = AppColors.fromPhoto(grey);

      expect(colors.bgCanvas, AppColors.dark.bgCanvas);
      expect(
        HSLColor.fromColor(colors.accentPrimary).hue,
        closeTo(HSLColor.fromColor(AppColors.dark.accentPrimary).hue, 1),
      );
    }
  });

  test('the nudge turns only the accent', () {
    const photo = Color(0xFF2B6CB0);
    final plain = AppColors.fromPhoto(photo);
    final nudged = AppColors.fromPhoto(photo, accentShift: 90);

    expect(nudged.bgCanvas, plain.bgCanvas);
    expect(HSLColor.fromColor(nudged.accentPrimary).hue, closeTo(301, 6));
  });
}
