import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(
    Brightness.light,
    AppColors.light,
    AppElevation.light,
    inverseAccent: AppColors.dark.accentPrimary,
  );

  static ThemeData dark() => _build(
    Brightness.dark,
    AppColors.dark,
    AppElevation.dark,
    inverseAccent: AppColors.dark.textOnAccent,
  );

  static ThemeData _build(
    Brightness brightness,
    AppColors colors,
    AppElevation elevation, {
    required Color inverseAccent,
  }) => ThemeData(
    brightness: brightness,
    fontFamily: 'Anuphan',
    scaffoldBackgroundColor: colors.bgCanvas,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.accentPrimary,
      onPrimary: colors.textOnAccent,
      secondary: colors.accentPickle,
      onSecondary: colors.textOnAccent,
      error: colors.stateDanger,
      onError: colors.bgCanvas,
      surface: colors.bgCanvas,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: colors.bgCanvas,
      surfaceContainerLow: colors.bgSurface,
      surfaceContainer: colors.bgSurface,
      surfaceContainerHigh: colors.bgSurface,
      surfaceContainerHighest: colors.bgSurface,
      inverseSurface: colors.textPrimary,
      onInverseSurface: colors.bgCanvas,
      inversePrimary: inverseAccent,
      outline: colors.borderSubtle,
      outlineVariant: colors.borderSubtle,
      scrim: colors.bgScrim,
    ),
    extensions: [
      colors,
      elevation,
      AppTypography.standard,
      AppSpacing.standard,
      AppRadii.standard,
    ],
  );
}
