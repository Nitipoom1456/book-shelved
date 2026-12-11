import 'package:material_ui/material_ui.dart';

const _paper50 = Color(0xFFFBF8F3);
const _paper100 = Color(0xFFF3EDE3);
const _paper200 = Color(0xFFE6DCCB);
const _ink900 = Color(0xFF1C1A17);
const _ink500 = Color(0xFF6E675D);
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
  );

  static const dark = AppColors(
    bgCanvas: _night950,
    bgSurface: _night900,
    bgGlass: _glassDark,
    bgGlassSolid: _glassSolidDark,
    bgScrim: _scrimDark,
    borderSubtle: _night800,
    borderGlass: _glassEdgeDark,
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
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  final Color bgCanvas;
  final Color bgSurface;
  final Color bgGlass;
  final Color bgGlassSolid;
  final Color bgScrim;
  final Color borderSubtle;
  final Color borderGlass;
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

  @override
  AppColors copyWith({
    Color? bgCanvas,
    Color? bgSurface,
    Color? bgGlass,
    Color? bgGlassSolid,
    Color? bgScrim,
    Color? borderSubtle,
    Color? borderGlass,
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
  }) => AppColors(
    bgCanvas: bgCanvas ?? this.bgCanvas,
    bgSurface: bgSurface ?? this.bgSurface,
    bgGlass: bgGlass ?? this.bgGlass,
    bgGlassSolid: bgGlassSolid ?? this.bgGlassSolid,
    bgScrim: bgScrim ?? this.bgScrim,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    borderGlass: borderGlass ?? this.borderGlass,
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
    );
  }
}
