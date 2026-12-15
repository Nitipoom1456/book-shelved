import 'dart:ui';

import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_dependencies.dart';

const _childKey = Key('glass-child');

Future<void> _pumpGlass(
  WidgetTester tester, {
  GlassQuality? quality,
  bool noise = true,
  BorderRadius? borderRadius,
  ThemeData? theme,
  Color? tint,
  bool edge = true,
}) async {
  Widget glass = GlassSurface(
    noise: noise,
    borderRadius: borderRadius,
    tint: tint,
    edge: edge,
    child: const SizedBox(key: _childKey, width: 120, height: 48),
  );
  if (quality != null) {
    glass = GlassQualityScope(quality: quality, child: glass);
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Scaffold(body: Center(child: glass)),
    ),
  );
}

BoxDecoration _decoration(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(GlassSurface),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return box.decoration as BoxDecoration;
}

void main() {
  group('full blur', () {
    testWidgets('is the default when no quality is set', (tester) async {
      await _pumpGlass(tester);

      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('blurs what is behind with sigma 12', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.blur);

      final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      expect(filter.filter, ImageFilter.blur(sigmaX: 12, sigmaY: 12));
    });

    testWidgets('clips the blur to the surface shape', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.blur);

      final clip = tester.widget<ClipRRect>(
        find.ancestor(
          of: find.byType(BackdropFilter),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clip.borderRadius, BorderRadius.circular(AppRadii.standard.md));
    });

    testWidgets('is tinted with the glass color and a glass border', (
      tester,
    ) async {
      await _pumpGlass(tester, quality: GlassQuality.blur);

      final decoration = _decoration(tester);
      expect(decoration.color, AppColors.light.bgGlass);
      expect(decoration.border, Border.all(color: AppColors.light.borderGlass));
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppRadii.standard.md),
      );
      expect(decoration.boxShadow, isNull);
    });

    testWidgets('adds a 4 % noise tile', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.blur);

      final image = _decoration(tester).image!;
      expect(image.image, const AssetImage('assets/textures/noise.png'));
      expect(image.opacity, 0.04);
      expect(image.repeat, ImageRepeat.repeat);
    });

    testWidgets('leaves the noise out when asked', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.blur, noise: false);

      expect(_decoration(tester).image, isNull);
    });

    testWidgets('uses the dark glass colors in the dark theme', (tester) async {
      await _pumpGlass(
        tester,
        quality: GlassQuality.blur,
        theme: AppTheme.dark(),
      );

      final decoration = _decoration(tester);
      expect(decoration.color, AppColors.dark.bgGlass);
      expect(decoration.border, Border.all(color: AppColors.dark.borderGlass));
    });
  });

  group('solid fallback', () {
    testWidgets('does not blur', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.solid);

      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('is tinted with the solid glass color and a low shadow', (
      tester,
    ) async {
      await _pumpGlass(tester, quality: GlassQuality.solid);

      final decoration = _decoration(tester);
      expect(decoration.color, AppColors.light.bgGlassSolid);
      expect(decoration.border, Border.all(color: AppColors.light.borderGlass));
      expect(decoration.boxShadow, AppElevation.light.low);
    });

    testWidgets('has no noise', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.solid);

      expect(_decoration(tester).image, isNull);
    });
  });

  group('tint', () {
    const tint = Color(0xFF3F4A6B);

    testWidgets('blends the tint at 24 % over the glass color', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.blur, tint: tint);

      expect(
        _decoration(tester).color,
        Color.alphaBlend(tint.withValues(alpha: 0.24), AppColors.light.bgGlass),
      );
    });

    testWidgets('tints the solid fallback too', (tester) async {
      await _pumpGlass(tester, quality: GlassQuality.solid, tint: tint);

      expect(
        _decoration(tester).color,
        Color.alphaBlend(
          tint.withValues(alpha: 0.24),
          AppColors.light.bgGlassSolid,
        ),
      );
    });
  });

  testWidgets('leaves the edge out when asked', (tester) async {
    await _pumpGlass(tester, edge: false);

    expect(_decoration(tester).border, isNull);
  });

  testWidgets('uses the radius it is given', (tester) async {
    final radius = BorderRadius.circular(AppRadii.standard.lg);
    await _pumpGlass(tester, quality: GlassQuality.blur, borderRadius: radius);

    expect(_decoration(tester).borderRadius, radius);
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      radius,
    );
  });

  testWidgets('shows its child', (tester) async {
    await _pumpGlass(tester);

    expect(find.byKey(_childKey), findsOneWidget);
  });

  group('GlassQualityScope', () {
    test('notifies only when the quality changes', () {
      const blur = GlassQualityScope(
        quality: GlassQuality.blur,
        child: SizedBox(),
      );
      const solid = GlassQualityScope(
        quality: GlassQuality.solid,
        child: SizedBox(),
      );

      expect(blur.updateShouldNotify(solid), isTrue);
      expect(blur.updateShouldNotify(blur), isFalse);
    });

    testWidgets('App puts the glass quality it is given at the root', (
      tester,
    ) async {
      await tester.pumpWidget(
        App(
          repositories: AppDependencies().providers,
          glassQuality: ValueNotifier(GlassQuality.solid),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(PilePage));
      expect(GlassQualityScope.of(context), GlassQuality.solid);
    });

    testWidgets('App follows the glass quality as it changes', (tester) async {
      final quality = ValueNotifier(GlassQuality.blur);
      addTearDown(quality.dispose);
      await tester.pumpWidget(
        App(repositories: AppDependencies().providers, glassQuality: quality),
      );
      await tester.pumpAndSettle();

      quality.value = GlassQuality.solid;
      await tester.pump();

      final context = tester.element(find.byType(PilePage));
      expect(GlassQualityScope.of(context), GlassQuality.solid);
    });

    testWidgets('App defaults to full blur', (tester) async {
      await tester.pumpWidget(App(repositories: AppDependencies().providers));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(PilePage));
      expect(GlassQualityScope.of(context), GlassQuality.blur);
    });
  });
}
