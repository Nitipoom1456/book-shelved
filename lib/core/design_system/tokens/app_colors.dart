import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const _paper50 = Color(0xFFFBF8F3);
const _paper100 = Color(0xFFF3EDE3);
const _paper200 = Color(0xFFE6DCCB);
const _ink900 = Color(0xFF1C1A17);
const _ink500 = Color(0xFF6E675D);
const _ink200 = Color(0xFFB8B0A4);
const _ink300 = Color(0xFFA39B8F);
const _night950 = Color(0xFF0F0E0C);
const _night900 = Color(0xFF1A1815);
const _night800 = Color(0xFF26231F);
const _tangerine500 = Color(0xFFE0703A);
const _tangerine300 = Color(0xFFF2A57E);
const _pickle500 = Color(0xFF8BA35A);
const _pickle300 = Color(0xFFB9CC8C);
const _brick500 = Color(0xFFB23A2A);
const _brick300 = Color(0xFFEF8A74);
const _paperAged = Color(0xFFE2CC98);
const _woodTop = Color(0xFFC99A6B);
const _woodMid = Color(0xFFB7865A);
const _woodBottom = Color(0xFF9C6F45);
const _woodEdge = Color(0xFF8A5F3A);
const _dusk950 = Color(0xFF161827);
const _dusk900 = Color(0xFF1F2236);
const _dusk800 = Color(0xFF2C3048);
const _rain950 = Color(0xFF11171C);
const _rain900 = Color(0xFF1A2229);
const _rain800 = Color(0xFF27313A);
const _lamp950 = Color(0xFF1B130E);
const _lamp900 = Color(0xFF261B14);
const _lamp800 = Color(0xFF36281D);
const _berry950 = Color(0xFF5A0A12);
const _berry900 = Color(0xFF3A0D13);
const _berry800 = Color(0xFF4E1A20);
const _wine = Color(0xFF2A0A0E);
const _wine700 = Color(0xFF7A0C1A);
const _blush200 = Color(0xFFF7E0DA);
const _blush400 = Color(0xFFCC958C);
const _photoGreyChroma = 0.08;
const _frostEdge = Color.from(
  alpha: 0.16,
  red: 255 / 255,
  green: 235 / 255,
  blue: 225 / 255,
);
const _coverEdgeLight = Color.from(
  alpha: 0.24,
  red: 28 / 255,
  green: 26 / 255,
  blue: 23 / 255,
);
const _coverEdgeNone = Color.from(
  alpha: 0,
  red: 28 / 255,
  green: 26 / 255,
  blue: 23 / 255,
);
const _dustLight = Color.from(
  alpha: 0.45,
  red: 110 / 255,
  green: 103 / 255,
  blue: 93 / 255,
);
const _dustDark = Color.from(
  alpha: 0.30,
  red: 230 / 255,
  green: 220 / 255,
  blue: 203 / 255,
);

const _glassLight = Color.from(
  alpha: 0.55,
  red: 255 / 255,
  green: 255 / 255,
  blue: 255 / 255,
);
const _glassDark = Color.from(
  alpha: 0.55,
  red: 38 / 255,
  green: 35 / 255,
  blue: 31 / 255,
);
const _glassEdgeLight = Color.from(
  alpha: 0.70,
  red: 255 / 255,
  green: 255 / 255,
  blue: 255 / 255,
);
const _glassEdgeDark = Color.from(
  alpha: 0.12,
  red: 255 / 255,
  green: 255 / 255,
  blue: 255 / 255,
);
const _glassSolidLight = Color.from(
  alpha: 0.92,
  red: 251 / 255,
  green: 248 / 255,
  blue: 243 / 255,
);
const _glassSolidDark = Color.from(
  alpha: 0.92,
  red: 38 / 255,
  green: 35 / 255,
  blue: 31 / 255,
);
const _scrimLight = Color.from(
  alpha: 0.40,
  red: 28 / 255,
  green: 26 / 255,
  blue: 23 / 255,
);
const _scrimDark = Color.from(
  alpha: 0.60,
  red: 15 / 255,
  green: 14 / 255,
  blue: 12 / 255,
);

class AppColors extends ThemeExtension<AppColors> {
  const new({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgGlass,
    required this.bgGlassSolid,
    required this.bgScrim,
    required this.borderSubtle,
    required this.borderGlass,
    required this.borderCover,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textOnAccent,
    required this.accentPrimary,
    required this.accentPickle,
    required this.stateDanger,
    required this.spinePageBlock,
    required this.spinePageAged,
    required this.spineDust,
    required this.brandCi,
    required this.shelfWoodTop,
    required this.shelfWoodMid,
    required this.shelfWoodBottom,
    required this.shelfWoodEdge,
    required this.brandOnCi,
  });

  static const light = AppColors(
    bgCanvas: _paper50,
    bgSurface: _paper100,
    bgGlass: _glassLight,
    bgGlassSolid: _glassSolidLight,
    bgScrim: _scrimLight,
    borderSubtle: _paper200,
    borderGlass: _glassEdgeLight,
    borderCover: _coverEdgeLight,
    textPrimary: _ink900,
    textSecondary: _ink500,
    textTertiary: _ink300,
    textOnAccent: _ink900,
    accentPrimary: _tangerine500,
    accentPickle: _pickle500,
    stateDanger: _brick500,
    spinePageBlock: _paper100,
    spinePageAged: _paperAged,
    spineDust: _dustLight,
    brandCi: _tangerine500,
    brandOnCi: _paper50,
    shelfWoodTop: _woodTop,
    shelfWoodMid: _woodMid,
    shelfWoodBottom: _woodBottom,
    shelfWoodEdge: _woodEdge,
  );

  static const dark = AppColors(
    bgCanvas: _night950,
    bgSurface: _night900,
    bgGlass: _glassDark,
    bgGlassSolid: _glassSolidDark,
    bgScrim: _scrimDark,
    borderSubtle: _night800,
    borderGlass: _glassEdgeDark,
    borderCover: _coverEdgeNone,
    textPrimary: _paper50,
    textSecondary: _ink300,
    textTertiary: _ink500,
    textOnAccent: _ink900,
    accentPrimary: _tangerine300,
    accentPickle: _pickle300,
    stateDanger: _brick300,
    spinePageBlock: _paper100,
    spinePageAged: _paperAged,
    spineDust: _dustDark,
    brandCi: _tangerine500,
    brandOnCi: _paper50,
    shelfWoodTop: _woodTop,
    shelfWoodMid: _woodMid,
    shelfWoodBottom: _woodBottom,
    shelfWoodEdge: _woodEdge,
  );

  static final AppColors dusk = _darkWith(_dusk950, _dusk900, _dusk800);

  static final AppColors rain = _darkWith(_rain950, _rain900, _rain800);

  static final AppColors cozyLibrary = _darkWith(_lamp950, _lamp900, _lamp800);

  static final AppColors christmas = _darkWith(_berry950, _berry900, _berry800)
      .copyWith(
        bgGlass: _wine.withValues(alpha: 0.72),
        borderGlass: _frostEdge,
        textSecondary: _blush200,
        textTertiary: _blush400,
        accentPrimary: _paper50,
        textOnAccent: _wine700,
      );

  static const accentNudge = 90.0;

  static const goalChartFill = 0.12;

  static AppColors fromPhoto(Color dominant, {double accentShift = 0}) {
    final channels = [dominant.r, dominant.g, dominant.b];
    final chroma = channels.reduce(math.max) - channels.reduce(math.min);
    final photo = HSLColor.fromColor(dominant);
    final grey = chroma < _photoGreyChroma;
    Color ground(double lightness, Color plain) => grey
        ? plain
        : photo
              .withSaturation(photo.saturation.clamp(0.15, 0.45))
              .withLightness(lightness)
              .toColor();
    final accent = grey
        ? HSLColor.fromColor(_tangerine300)
        : photo
              .withSaturation(photo.saturation.clamp(0.55, 0.8))
              .withLightness(0.74);
    return _darkWith(
      ground(0.07, _night950),
      ground(0.12, _night900),
      ground(0.19, _night800),
    ).copyWith(
      accentPrimary: accent.withHue((accent.hue + accentShift) % 360).toColor(),
    );
  }

  static AppColors _darkWith(Color canvas, Color surface, Color border) =>
      dark.copyWith(
        bgCanvas: canvas,
        bgSurface: surface,
        borderSubtle: border,
        bgGlass: surface.withValues(alpha: _glassDark.a),
        bgGlassSolid: surface.withValues(alpha: _glassSolidDark.a),
        textSecondary: _ink200,
      );

  static const wrappedWashLight = 0.75;
  static const wrappedWashDark = 0.45;
  static const wrappedTrack = 0.25;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  final Color bgCanvas;
  final Color bgSurface;
  final Color bgGlass;
  final Color bgGlassSolid;
  final Color bgScrim;
  final Color borderSubtle;
  final Color borderGlass;
  final Color borderCover;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textOnAccent;
  final Color accentPrimary;
  final Color accentPickle;
  final Color stateDanger;
  final Color spinePageBlock;
  final Color spinePageAged;
  final Color spineDust;
  final Color brandCi;
  final Color brandOnCi;
  final Color shelfWoodTop;
  final Color shelfWoodMid;
  final Color shelfWoodBottom;
  final Color shelfWoodEdge;

  @override
  AppColors copyWith({
    Color? bgCanvas,
    Color? bgSurface,
    Color? bgGlass,
    Color? bgGlassSolid,
    Color? bgScrim,
    Color? borderSubtle,
    Color? borderGlass,
    Color? borderCover,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textOnAccent,
    Color? accentPrimary,
    Color? accentPickle,
    Color? stateDanger,
    Color? spinePageBlock,
    Color? spinePageAged,
    Color? spineDust,
    Color? brandCi,
    Color? brandOnCi,
    Color? shelfWoodTop,
    Color? shelfWoodMid,
    Color? shelfWoodBottom,
    Color? shelfWoodEdge,
  }) => AppColors(
    bgCanvas: bgCanvas ?? this.bgCanvas,
    bgSurface: bgSurface ?? this.bgSurface,
    bgGlass: bgGlass ?? this.bgGlass,
    bgGlassSolid: bgGlassSolid ?? this.bgGlassSolid,
    bgScrim: bgScrim ?? this.bgScrim,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    borderGlass: borderGlass ?? this.borderGlass,
    borderCover: borderCover ?? this.borderCover,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textTertiary: textTertiary ?? this.textTertiary,
    textOnAccent: textOnAccent ?? this.textOnAccent,
    accentPrimary: accentPrimary ?? this.accentPrimary,
    accentPickle: accentPickle ?? this.accentPickle,
    stateDanger: stateDanger ?? this.stateDanger,
    spinePageBlock: spinePageBlock ?? this.spinePageBlock,
    spinePageAged: spinePageAged ?? this.spinePageAged,
    spineDust: spineDust ?? this.spineDust,
    brandCi: brandCi ?? this.brandCi,
    brandOnCi: brandOnCi ?? this.brandOnCi,
    shelfWoodTop: shelfWoodTop ?? this.shelfWoodTop,
    shelfWoodMid: shelfWoodMid ?? this.shelfWoodMid,
    shelfWoodBottom: shelfWoodBottom ?? this.shelfWoodBottom,
    shelfWoodEdge: shelfWoodEdge ?? this.shelfWoodEdge,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bgCanvas: mix(bgCanvas, other.bgCanvas),
      bgSurface: mix(bgSurface, other.bgSurface),
      bgGlass: mix(bgGlass, other.bgGlass),
      bgGlassSolid: mix(bgGlassSolid, other.bgGlassSolid),
      bgScrim: mix(bgScrim, other.bgScrim),
      borderSubtle: mix(borderSubtle, other.borderSubtle),
      borderGlass: mix(borderGlass, other.borderGlass),
      borderCover: mix(borderCover, other.borderCover),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textTertiary: mix(textTertiary, other.textTertiary),
      textOnAccent: mix(textOnAccent, other.textOnAccent),
      accentPrimary: mix(accentPrimary, other.accentPrimary),
      accentPickle: mix(accentPickle, other.accentPickle),
      stateDanger: mix(stateDanger, other.stateDanger),
      spinePageBlock: mix(spinePageBlock, other.spinePageBlock),
      spinePageAged: mix(spinePageAged, other.spinePageAged),
      spineDust: mix(spineDust, other.spineDust),
      brandCi: mix(brandCi, other.brandCi),
      brandOnCi: mix(brandOnCi, other.brandOnCi),
      shelfWoodTop: mix(shelfWoodTop, other.shelfWoodTop),
      shelfWoodMid: mix(shelfWoodMid, other.shelfWoodMid),
      shelfWoodBottom: mix(shelfWoodBottom, other.shelfWoodBottom),
      shelfWoodEdge: mix(shelfWoodEdge, other.shelfWoodEdge),
    );
  }
}
