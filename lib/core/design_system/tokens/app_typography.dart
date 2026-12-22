import 'package:material_ui/material_ui.dart';

const _fraunces = 'Fraunces';
const _anuphan = 'Anuphan';

class AppTypography extends ThemeExtension<AppTypography> {
  const new({
    required this.heroNumber,
    required this.displayTitle,
    required this.bookTitle,
    required this.body,
    required this.bodySecondary,
    required this.labelMedium,
    required this.labelCaps,
    required this.story,
  });

  static const standard = AppTypography(
    heroNumber: TextStyle(
      fontFamily: _fraunces,
      fontFamilyFallback: [_anuphan],
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation('opsz', 64)],
      fontSize: 64,
      height: 1,
      letterSpacing: 0,
    ),
    displayTitle: TextStyle(
      fontFamily: _fraunces,
      fontFamilyFallback: [_anuphan],
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('opsz', 32)],
      fontSize: 32,
      height: 1.1,
      letterSpacing: 0,
    ),
    bookTitle: TextStyle(
      fontFamily: _fraunces,
      fontFamilyFallback: [_anuphan],
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('opsz', 22)],
      fontSize: 22,
      height: 1.25,
      letterSpacing: 0,
    ),
    body: TextStyle(
      fontFamily: _anuphan,
      fontWeight: FontWeight.w400,
      fontSize: 16,
      height: 1.5,
      letterSpacing: 0,
    ),
    bodySecondary: TextStyle(
      fontFamily: _anuphan,
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.45,
      letterSpacing: 0,
    ),
    labelMedium: TextStyle(
      fontFamily: _anuphan,
      fontWeight: FontWeight.w500,
      fontSize: 13,
      height: 1.3,
      letterSpacing: 0,
    ),
    labelCaps: TextStyle(
      fontFamily: _anuphan,
      fontWeight: FontWeight.w600,
      fontSize: 11,
      height: 1.3,
      letterSpacing: 0.88,
    ),
    story: TextStyle(
      fontFamily: _fraunces,
      fontFamilyFallback: [_anuphan],
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation('opsz', 96)],
      fontSize: 96,
      height: 0.95,
      letterSpacing: -1.92,
    ),
  );

  static AppTypography of(BuildContext context) =>
      Theme.of(context).extension<AppTypography>()!;

  final TextStyle heroNumber;
  final TextStyle displayTitle;
  final TextStyle bookTitle;
  final TextStyle body;
  final TextStyle bodySecondary;
  final TextStyle labelMedium;
  final TextStyle labelCaps;
  final TextStyle story;

  TextStyle labelCapsFor(Locale locale) => locale.languageCode == 'th'
      ? labelCaps.copyWith(letterSpacing: 0)
      : labelCaps;

  TextStyle storyFor(Locale locale) => locale.languageCode == 'th'
      ? story.copyWith(height: 1.1, letterSpacing: 0)
      : story;

  @override
  AppTypography copyWith({
    TextStyle? heroNumber,
    TextStyle? displayTitle,
    TextStyle? bookTitle,
    TextStyle? body,
    TextStyle? bodySecondary,
    TextStyle? labelMedium,
    TextStyle? labelCaps,
    TextStyle? story,
  }) => AppTypography(
    heroNumber: heroNumber ?? this.heroNumber,
    displayTitle: displayTitle ?? this.displayTitle,
    bookTitle: bookTitle ?? this.bookTitle,
    body: body ?? this.body,
    bodySecondary: bodySecondary ?? this.bodySecondary,
    labelMedium: labelMedium ?? this.labelMedium,
    labelCaps: labelCaps ?? this.labelCaps,
    story: story ?? this.story,
  );

  @override
  AppTypography lerp(ThemeExtension<AppTypography>? other, double t) {
    if (other is! AppTypography) return this;
    TextStyle mix(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypography(
      heroNumber: mix(heroNumber, other.heroNumber),
      displayTitle: mix(displayTitle, other.displayTitle),
      bookTitle: mix(bookTitle, other.bookTitle),
      body: mix(body, other.body),
      bodySecondary: mix(bodySecondary, other.bodySecondary),
      labelMedium: mix(labelMedium, other.labelMedium),
      labelCaps: mix(labelCaps, other.labelCaps),
      story: mix(story, other.story),
    );
  }
}
