import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_background.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/custom_theme_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _photo = ThemePhoto(
  file: 'a.png',
  dominant: 0xFF336699,
  lightest: [0xFFFFFFFF, 0xFF88AACC],
);

void main() {
  test('reads back what it wrote', () {
    for (final theme in [
      for (final scene in ThemeScene.values)
        for (final palette in AppTheme.all)
          CustomTheme(scene: scene, paletteId: palette.id),
      const CustomTheme(photo: _photo, accentShift: -35),
    ]) {
      expect(CustomTheme.tryDecode(theme.encode()), theme);
    }
  });

  test('anything else is no theme, not a crash', () {
    final good = const CustomTheme(photo: _photo).encode();
    for (final source in [
      null,
      '',
      '[]',
      '{}',
      'not json',
      good.replaceFirst('aurora', 'lava'),
      good.replaceFirst('"rain"', '"gone"'),
      good.replaceFirst('4281558681', '"blue"'),
      good.replaceFirst('[', '["x",'),
    ]) {
      expect(CustomTheme.tryDecode(source), isNull, reason: '$source');
    }
  });

  test('a far-off accent is pulled back into range', () {
    final source = const CustomTheme(accentShift: 5)
        .encode()
        .replaceFirst('5.0', '4000');

    expect(CustomTheme.tryDecode(source)?.accentShift, AppColors.accentNudge);
  });

  group('built', () {
    late CustomThemeBuilder builder;

    setUp(() => builder = CustomThemeBuilder((_) async => null));

    test('a mix keeps the palette, and Paper keeps following the phone', () {
      final rain = builder.build(const CustomTheme());
      final paper = builder.build(const CustomTheme(paletteId: 'paper'));

      expect(rain.palette, same(AppColors.rain));
      expect(rain.mode, ThemeMode.dark);
      expect(paper.mode, ThemeMode.system);
    });

    test('snow in Christmas colors is not the Christmas theme', () {
      final theme = builder.build(
        const CustomTheme(scene: ThemeScene.snow, paletteId: 'christmas'),
      );

      expect(theme.background, isNot(isA<ChristmasBackground>()));
      expect(theme.season, isNull);
    });

    test('a photo theme is dark and dimmed', () {
      final theme = builder.build(const CustomTheme(photo: _photo));

      expect(theme.mode, ThemeMode.dark);
      expect(theme.background.moves, isFalse);
      expect(
        theme.background.tones(theme.palette!).map((c) => c.computeLuminance()),
        everyElement(lessThan(0.1)),
      );
    });

    test('nudging the accent does not open the photo again', () {
      final before = builder.build(const CustomTheme(photo: _photo));
      final after = builder.build(
        const CustomTheme(photo: _photo, accentShift: 10),
      );

      expect(after.background, same(before.background));
      expect(
        after.palette!.accentPrimary,
        isNot(before.palette!.accentPrimary),
      );
    });

    test('the same theme is the same instance', () {
      expect(
        builder.build(const CustomTheme()),
        same(builder.build(const CustomTheme())),
      );
    });
  });
}
