import 'package:book_shelved/core/design_system/themes/app_background.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_background.dart';
import 'package:book_shelved/core/design_system/themes/scene_backgrounds.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/entitlement/theme_kind.dart';
import 'package:material_ui/material_ui.dart';

final class AppTheme {
  const new({
    required this.id,
    required this.kind,
    required this.background,
    this.palette,
  });

  static const paper = AppTheme(
    id: 'paper',
    kind: PresetTheme(),
    background: PaperBackground(),
  );

  static final dusk = AppTheme(
    id: 'dusk',
    kind: const PresetTheme(),
    background: DuskBackground(),
    palette: AppColors.dusk,
  );

  static final rain = AppTheme(
    id: 'rain',
    kind: const PresetTheme(),
    background: RainBackground(),
    palette: AppColors.rain,
  );

  static final cozyLibrary = AppTheme(
    id: 'cozy_library',
    kind: const PresetTheme(),
    background: CozyLibraryBackground(),
    palette: AppColors.cozyLibrary,
  );

  static final christmas = AppTheme(
    id: 'christmas',
    kind: const SeasonalTheme(
      Season(startMonth: 12, startDay: 1, endMonth: 12, endDay: 31),
    ),
    background: ChristmasBackground(),
    palette: AppColors.christmas,
  );

  static final List<AppTheme> all = [paper, dusk, rain, cozyLibrary, christmas];

  static AppTheme byId(String? id) =>
      all.firstWhere((theme) => theme.id == id, orElse: () => paper);

  static ThemeData light() => paper.data(Brightness.light);

  static ThemeData dark() => paper.data(Brightness.dark);

  final String id;
  final ThemeKind kind;
  final BackgroundPainter background;
  final AppColors? palette;

  ThemeMode get mode => palette == null ? ThemeMode.system : ThemeMode.dark;

  Season? get season => switch (kind) {
    SeasonalTheme(:final season) => season,
    PresetTheme() || CustomThemeKind() => null,
  };

  ThemeData data(Brightness brightness) => switch ((palette, brightness)) {
    (final palette?, _) => _build(Brightness.dark, palette),
    (null, Brightness.light) => _build(Brightness.light, AppColors.light),
    (null, Brightness.dark) => _build(Brightness.dark, AppColors.dark),
  };

  ThemeData _build(Brightness brightness, AppColors colors) {
    final light = brightness == Brightness.light;
    return _theme(
      brightness,
      colors,
      light ? AppElevation.light : AppElevation.dark,
      AppBackground(background),
      inverseAccent: light
          ? AppColors.dark.accentPrimary
          : AppColors.dark.textOnAccent,
    );
  }

  static ThemeData _theme(
    Brightness brightness,
    AppColors colors,
    AppElevation elevation,
    AppBackground background, {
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
      background,
      AppTypography.standard,
      AppSpacing.standard,
      AppRadii.standard,
    ],
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.bgCanvas,
      modalBackgroundColor: colors.bgCanvas,
      dragHandleColor: colors.borderSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.standard.xl),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.bgSurface,
      hintStyle: AppTypography.standard.body.copyWith(
        color: colors.textTertiary,
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppSpacing.standard.lg,
        vertical: AppSpacing.standard.md,
      ),
      border: _inputBorder(Colors.transparent),
      enabledBorder: _inputBorder(Colors.transparent),
      focusedBorder: _inputBorder(colors.accentPrimary),
      errorBorder: _inputBorder(colors.stateDanger),
      focusedErrorBorder: _inputBorder(colors.stateDanger),
    ),
  );

  static OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.standard.md),
    borderSide: BorderSide(color: color),
  );
}
