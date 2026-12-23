import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Map<String, Color> _byTokenName(AppColors c) => {
  'color/bg/canvas': c.bgCanvas,
  'color/bg/surface': c.bgSurface,
  'color/bg/glass': c.bgGlass,
  'color/bg/glass-solid': c.bgGlassSolid,
  'color/bg/scrim': c.bgScrim,
  'color/border/subtle': c.borderSubtle,
  'color/border/glass': c.borderGlass,
  'color/border/cover': c.borderCover,
  'color/text/primary': c.textPrimary,
  'color/text/secondary': c.textSecondary,
  'color/text/tertiary': c.textTertiary,
  'color/text/on-accent': c.textOnAccent,
  'color/accent/primary': c.accentPrimary,
  'color/accent/pickle': c.accentPickle,
  'color/state/danger': c.stateDanger,
  'color/spine/page-block': c.spinePageBlock,
  'color/spine/page-aged': c.spinePageAged,
  'color/spine/dust': c.spineDust,
  'color/brand/ci': c.brandCi,
  'color/brand/on-ci': c.brandOnCi,
  'color/shelf/wood-top': c.shelfWoodTop,
  'color/shelf/wood-mid': c.shelfWoodMid,
  'color/shelf/wood-bottom': c.shelfWoodBottom,
  'color/shelf/wood-edge': c.shelfWoodEdge,
};

const _light = {
  'color/bg/canvas': (0xFBF8F3, 1.0),
  'color/bg/surface': (0xF3EDE3, 1.0),
  'color/bg/glass': (0xFFFFFF, 0.55),
  'color/bg/glass-solid': (0xFBF8F3, 0.92),
  'color/bg/scrim': (0x1C1A17, 0.40),
  'color/border/subtle': (0xE6DCCB, 1.0),
  'color/border/glass': (0xFFFFFF, 0.70),
  'color/border/cover': (0x1C1A17, 0.24),
  'color/text/primary': (0x1C1A17, 1.0),
  'color/text/secondary': (0x6E675D, 1.0),
  'color/text/tertiary': (0xA39B8F, 1.0),
  'color/text/on-accent': (0x1C1A17, 1.0),
  'color/accent/primary': (0xE0703A, 1.0),
  'color/accent/pickle': (0x8BA35A, 1.0),
  'color/state/danger': (0xB23A2A, 1.0),
  'color/spine/page-block': (0xF3EDE3, 1.0),
  'color/spine/page-aged': (0xE2CC98, 1.0),
  'color/spine/dust': (0x6E675D, 0.45),
  'color/brand/ci': (0xE0703A, 1.0),
  'color/brand/on-ci': (0xFBF8F3, 1.0),
  'color/shelf/wood-top': (0xC99A6B, 1.0),
  'color/shelf/wood-mid': (0xB7865A, 1.0),
  'color/shelf/wood-bottom': (0x9C6F45, 1.0),
  'color/shelf/wood-edge': (0x8A5F3A, 1.0),
};

const _dark = {
  'color/bg/canvas': (0x0F0E0C, 1.0),
  'color/bg/surface': (0x1A1815, 1.0),
  'color/bg/glass': (0x26231F, 0.55),
  'color/bg/glass-solid': (0x26231F, 0.92),
  'color/bg/scrim': (0x0F0E0C, 0.60),
  'color/border/subtle': (0x26231F, 1.0),
  'color/border/glass': (0xFFFFFF, 0.12),
  'color/border/cover': (0x1C1A17, 0.0),
  'color/text/primary': (0xFBF8F3, 1.0),
  'color/text/secondary': (0xA39B8F, 1.0),
  'color/text/tertiary': (0x6E675D, 1.0),
  'color/text/on-accent': (0x1C1A17, 1.0),
  'color/accent/primary': (0xF2A57E, 1.0),
  'color/accent/pickle': (0xB9CC8C, 1.0),
  'color/state/danger': (0xEF8A74, 1.0),
  'color/spine/page-block': (0xF3EDE3, 1.0),
  'color/spine/page-aged': (0xE2CC98, 1.0),
  'color/spine/dust': (0xE6DCCB, 0.30),
  'color/brand/ci': (0xE0703A, 1.0),
  'color/brand/on-ci': (0xFBF8F3, 1.0),
  'color/shelf/wood-top': (0xC99A6B, 1.0),
  'color/shelf/wood-mid': (0xB7865A, 1.0),
  'color/shelf/wood-bottom': (0x9C6F45, 1.0),
  'color/shelf/wood-edge': (0x8A5F3A, 1.0),
};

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

void _expectMatches(AppColors colors, Map<String, (int, double)> expected) {
  final actual = _byTokenName(colors);
  expect(actual.keys, unorderedEquals(expected.keys));
  for (final MapEntry(key: name, value: (rgb, alpha)) in expected.entries) {
    final color = actual[name]!;
    expect(color.toARGB32() & 0xFFFFFF, rgb, reason: name);
    expect(color.a, closeTo(alpha, 0.005), reason: name);
  }
}

void main() {
  test('light colors match the design tokens', () {
    _expectMatches(AppColors.light, _light);
  });

  test('dark colors match the design tokens', () {
    _expectMatches(AppColors.dark, _dark);
  });

  for (final (name, colors) in [
    ('light', AppColors.light),
    ('dark', AppColors.dark),
  ]) {
    test('$name text pairs meet WCAG AA contrast', () {
      final pairs = {
        'text/primary on canvas': (colors.textPrimary, colors.bgCanvas),
        'text/primary on surface': (colors.textPrimary, colors.bgSurface),
        'text/secondary on canvas': (colors.textSecondary, colors.bgCanvas),
        'text/secondary on surface': (colors.textSecondary, colors.bgSurface),
        'text/on-accent on accent': (colors.textOnAccent, colors.accentPrimary),
        'text/on-accent on pickle': (colors.textOnAccent, colors.accentPickle),
        'state/danger on canvas': (colors.stateDanger, colors.bgCanvas),
      };
      for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
        expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: label);
      }
    });
  }

  test('the brand mark meets the 3:1 contrast for graphics in both modes', () {
    for (final colors in [AppColors.light, AppColors.dark]) {
      expect(
        _contrast(colors.brandOnCi, colors.brandCi),
        greaterThanOrEqualTo(3),
      );
    }
  });

  test('copyWith replaces only the given color', () {
    final changed = AppColors.light.copyWith(accentPrimary: Colors.blue);

    expect(changed.accentPrimary, Colors.blue);
    expect(changed.bgCanvas, AppColors.light.bgCanvas);
    expect(changed.stateDanger, AppColors.light.stateDanger);
  });

  test('lerp blends every color between light and dark', () {
    final half = AppColors.light.lerp(AppColors.dark, 0.5);
    final light = _byTokenName(AppColors.light);
    final dark = _byTokenName(AppColors.dark);

    _byTokenName(half).forEach((name, color) {
      expect(color, Color.lerp(light[name], dark[name], 0.5), reason: name);
    });
  });

  test('lerp with something that is not AppColors keeps the colors', () {
    expect(AppColors.light.lerp(null, 0.5), same(AppColors.light));
  });

  testWidgets('of reads the colors from the theme', (tester) async {
    late AppColors found;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        home: Builder(
          builder: (context) {
            found = AppColors.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(found, same(AppColors.dark));
  });
}
