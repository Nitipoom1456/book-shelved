import 'dart:math' as math;

import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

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

      test('sheets sit on bg/canvas with radius/xl top corners', () {
        final sheets = theme.bottomSheetTheme;

        expect(sheets.backgroundColor, colors.bgCanvas);
        expect(sheets.modalBackgroundColor, colors.bgCanvas);
        expect(
          (sheets.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.vertical(top: Radius.circular(AppRadii.standard.xl)),
        );
      });

      test('fills inputs with bg/surface and rounds them with radius/md', () {
        final inputs = theme.inputDecorationTheme;
        final border = inputs.enabledBorder! as OutlineInputBorder;
        final focused = inputs.focusedBorder! as OutlineInputBorder;

        expect(inputs.filled, isTrue);
        expect(inputs.fillColor, colors.bgSurface);
        expect(
          border.borderRadius,
          BorderRadius.circular(AppRadii.standard.md),
        );
        expect(focused.borderSide.color, colors.accentPrimary);
        expect(
          (inputs.errorBorder! as OutlineInputBorder).borderSide.color,
          colors.stateDanger,
        );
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

      test('does not tint surfaces with the accent', () {
        expect(theme.colorScheme.surfaceTint, Colors.transparent);
      });

      test('raised surfaces stand out from the page', () {
        final scheme = theme.colorScheme;
        expect(scheme.surfaceContainerLowest, colors.bgCanvas);
        for (final container in [
          scheme.surfaceContainerLow,
          scheme.surfaceContainer,
          scheme.surfaceContainerHigh,
          scheme.surfaceContainerHighest,
        ]) {
          expect(container, colors.bgSurface);
        }
      });

      test('inverse colors meet WCAG AA', () {
        final scheme = theme.colorScheme;
        expect(
          _contrast(scheme.onInverseSurface, scheme.inverseSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.inversePrimary, scheme.inverseSurface),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('uses Anuphan for UI text', () {
        expect(theme.textTheme.bodyMedium?.fontFamily, 'Anuphan');
      });
    });
  }

  testWidgets('App uses the light and dark themes', (tester) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.extension<AppColors>(), same(AppColors.light));
    expect(app.darkTheme?.extension<AppColors>(), same(AppColors.dark));
    expect(app.themeMode, ThemeMode.system);
  });

  group('every theme', () {
    for (final theme in AppTheme.all) {
      final brightnesses = theme.palette == null
          ? Brightness.values
          : [Brightness.dark];
      for (final brightness in brightnesses) {
        final colors = theme.data(brightness).extension<AppColors>()!;
        test('${theme.id} ${brightness.name}: text on glass meets WCAG AA', () {
          for (final tone in theme.background.tones(colors)) {
            final glass = Color.alphaBlend(colors.bgGlass, tone);
            expect(
              _contrast(colors.textPrimary, glass),
              greaterThanOrEqualTo(4.5),
              reason: 'primary over $tone',
            );
            expect(
              _contrast(colors.textSecondary, glass),
              greaterThanOrEqualTo(4.5),
              reason: 'secondary over $tone',
            );
          }
        });
      }
    }

    test('a fixed palette is always dark', () {
      for (final theme in AppTheme.all.where((t) => t.palette != null)) {
        expect(theme.mode, ThemeMode.dark);
        expect(theme.data(Brightness.light).brightness, Brightness.dark);
      }
    });

    test('ids are unique and found again', () {
      for (final theme in AppTheme.all) {
        expect(AppTheme.byId(theme.id), same(theme));
      }
    });
  });

  testWidgets('App applies the saved theme', (tester) async {
    final deps = AppDependencies();
    deps.themes.themeId = 'rain';
    await tester.pumpWidget(App(repositories: deps.providers));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.darkTheme?.extension<AppColors>(), same(AppColors.rain));
    expect(app.themeMode, ThemeMode.dark);
  });
}
