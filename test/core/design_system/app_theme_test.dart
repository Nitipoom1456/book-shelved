import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (name, theme, brightness, colors, elevation) in [
    (
      'light',
      AppTheme.light(),
      Brightness.light,
      AppColors.light,
      AppElevation.light,
    ),
    (
      'dark',
      AppTheme.dark(),
      Brightness.dark,
      AppColors.dark,
      AppElevation.dark,
    ),
  ]) {
    group('$name theme', () {
      test('carries every token extension', () {
        expect(theme.extension<AppColors>(), same(colors));
        expect(theme.extension<AppElevation>(), same(elevation));
        expect(theme.extension<AppTypography>(), same(AppTypography.standard));
        expect(theme.extension<AppSpacing>(), same(AppSpacing.standard));
        expect(theme.extension<AppRadii>(), same(AppRadii.standard));
      });

      test('uses the token colors for the screen and text', () {
        expect(theme.brightness, brightness);
        expect(theme.scaffoldBackgroundColor, colors.bgCanvas);
        expect(theme.colorScheme.primary, colors.accentPrimary);
        expect(theme.colorScheme.onPrimary, colors.textOnAccent);
        expect(theme.colorScheme.surface, colors.bgCanvas);
        expect(theme.colorScheme.onSurface, colors.textPrimary);
        expect(theme.colorScheme.error, colors.stateDanger);
        expect(theme.textTheme.bodyMedium?.color, colors.textPrimary);
      });

      test('uses Anuphan for UI text', () {
        expect(theme.textTheme.bodyMedium?.fontFamily, 'Anuphan');
      });
    });
  }

  testWidgets('App uses the light and dark themes', (tester) async {
    await tester.pumpWidget(const App());

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.extension<AppColors>(), same(AppColors.light));
    expect(app.darkTheme?.extension<AppColors>(), same(AppColors.dark));
    expect(app.themeMode, ThemeMode.system);
  });
}
