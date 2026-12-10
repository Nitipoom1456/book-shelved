import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<T> _readFromTheme<T>(
  WidgetTester tester,
  ThemeExtension<dynamic> extension,
  T Function(BuildContext context) read,
) async {
  late T found;
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [extension]),
      home: Builder(
        builder: (context) {
          found = read(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return found;
}

void main() {
  group('AppSpacing', () {
    const s = AppSpacing.standard;

    test('matches the design tokens', () {
      expect(
        {
          'spacing/xs': s.xs,
          'spacing/sm': s.sm,
          'spacing/md': s.md,
          'spacing/lg': s.lg,
          'spacing/xl': s.xl,
          'spacing/2xl': s.xxl,
          'spacing/3xl': s.xxxl,
        },
        {
          'spacing/xs': 4,
          'spacing/sm': 8,
          'spacing/md': 12,
          'spacing/lg': 16,
          'spacing/xl': 24,
          'spacing/2xl': 32,
          'spacing/3xl': 48,
        },
      );
    });

    test('the screen margin is spacing/xl', () {
      expect(s.screenMargin, s.xl);
    });

    test('copyWith and lerp', () {
      final wider = s.copyWith(xl: 40);

      expect(wider.xl, 40);
      expect(wider.lg, s.lg);
      expect(s.lerp(wider, 0.5).xl, 32);
      expect(s.lerp(null, 0.5), same(s));
    });

    testWidgets('of reads the spacing from the theme', (tester) async {
      final found = await _readFromTheme(tester, s, AppSpacing.of);
      expect(found, same(s));
    });
  });

  group('AppRadii', () {
    const r = AppRadii.standard;

    test('matches the design tokens', () {
      expect(
        {
          'radius/xs': r.xs,
          'radius/sm': r.sm,
          'radius/md': r.md,
          'radius/lg': r.lg,
          'radius/xl': r.xl,
          'radius/full': r.full,
        },
        {
          'radius/xs': 4,
          'radius/sm': 8,
          'radius/md': 16,
          'radius/lg': 24,
          'radius/xl': 32,
          'radius/full': 999,
        },
      );
    });

    test('copyWith and lerp', () {
      final rounder = r.copyWith(md: 20);

      expect(rounder.md, 20);
      expect(rounder.sm, r.sm);
      expect(r.lerp(rounder, 0.5).md, 18);
      expect(r.lerp(null, 0.5), same(r));
    });

    testWidgets('of reads the radii from the theme', (tester) async {
      final found = await _readFromTheme(tester, r, AppRadii.of);
      expect(found, same(r));
    });
  });

  group('AppElevation', () {
    const ink900 = Color(0xFF1C1A17);
    const black = Color(0xFF000000);

    void expectShadow(
      List<BoxShadow> shadows, {
      required double y,
      required double blur,
      required Color color,
      required double alpha,
    }) {
      expect(shadows, hasLength(1));
      final shadow = shadows.single;
      expect(shadow.offset, Offset(0, y));
      expect(shadow.blurRadius, blur);
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.toARGB32() & 0xFFFFFF, color.toARGB32() & 0xFFFFFF);
      expect(shadow.color.a, closeTo(alpha, 0.005));
    }

    test('light shadows are warm ink', () {
      const e = AppElevation.light;
      expectShadow(e.low, y: 1, blur: 2, color: ink900, alpha: 0.08);
      expectShadow(e.mid, y: 4, blur: 12, color: ink900, alpha: 0.12);
      expectShadow(e.high, y: 12, blur: 32, color: ink900, alpha: 0.18);
    });

    test('dark shadows are black and stronger', () {
      const e = AppElevation.dark;
      expectShadow(e.low, y: 1, blur: 2, color: black, alpha: 0.30);
      expectShadow(e.mid, y: 4, blur: 12, color: black, alpha: 0.40);
      expectShadow(e.high, y: 12, blur: 32, color: black, alpha: 0.50);
    });

    test('copyWith and lerp', () {
      const none = <BoxShadow>[];
      final flat = AppElevation.light.copyWith(high: none);

      expect(flat.high, none);
      expect(flat.low, AppElevation.light.low);
      expect(
        AppElevation.light.lerp(AppElevation.dark, 1).mid,
        AppElevation.dark.mid,
      );
      expect(AppElevation.light.lerp(null, 0.5), same(AppElevation.light));
    });

    testWidgets('of reads the elevation from the theme', (tester) async {
      final found = await _readFromTheme(
        tester,
        AppElevation.dark,
        AppElevation.of,
      );
      expect(found, same(AppElevation.dark));
    });
  });

  test('AppSizes match docs/design-tokens.md', () {
    expect(AppSizes.coverSmall, 40);
    expect(AppSizes.coverMedium, 72);
    expect(AppSizes.inlineSpinner, 20);
    expect(AppSizes.inlineSpinnerStroke, 2);
    expect(AppSizes.cameraPreview, 280);
    expect(AppSizes.sheetHeightFactor, 0.92);
    expect(AppSizes.deskCover, 56);
    expect(AppSizes.dashLength, 6);
    expect(AppSizes.dashGap, 4);
    expect(AppSizes.hairline, 1);
    expect(AppSizes.focusLabelMaxWidth, 220);
  });
}
