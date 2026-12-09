import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/gallery/dev_gallery_page.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpGallery(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.light(), home: const DevGalleryPage()),
  );
}

void main() {
  testWidgets('shows a light and a dark section', (tester) async {
    await _pumpGallery(tester);

    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
  });

  testWidgets('shows every token in both modes', (tester) async {
    await _pumpGallery(tester);

    const names = [
      'color/bg/canvas',
      'color/bg/surface',
      'color/bg/glass',
      'color/bg/glass-solid',
      'color/bg/scrim',
      'color/border/subtle',
      'color/border/glass',
      'color/text/primary',
      'color/text/secondary',
      'color/text/tertiary',
      'color/text/on-accent',
      'color/accent/primary',
      'color/accent/pickle',
      'color/state/danger',
      'Display/Hero number',
      'Display/Title',
      'Heading/Book title',
      'Body/Regular',
      'Body/Secondary',
      'Label/Medium',
      'Label/Caps',
      'spacing/xs',
      'spacing/sm',
      'spacing/md',
      'spacing/lg',
      'spacing/xl',
      'spacing/2xl',
      'spacing/3xl',
      'radius/xs',
      'radius/sm',
      'radius/md',
      'radius/lg',
      'radius/xl',
      'radius/full',
      'elevation/low',
      'elevation/mid',
      'elevation/high',
      'instant',
      'quick',
      'standard',
      'emphasized',
      'slow',
      'springSoft',
      'springBouncy',
      'springSnappy',
      'springWobble',
      'springCalm',
    ];
    for (final name in names) {
      expect(find.text(name), findsNWidgets(2), reason: name);
    }
  });

  testWidgets('shows glass in both qualities in both modes', (tester) async {
    await _pumpGallery(tester);

    final qualities = tester
        .elementList(find.byType(GlassSurface))
        .map(GlassQualityScope.of)
        .toList();
    expect(
      qualities,
      unorderedEquals([
        GlassQuality.blur,
        GlassQuality.solid,
        GlassQuality.blur,
        GlassQuality.solid,
      ]),
    );
  });

  testWidgets('draws each section with its own theme', (tester) async {
    await _pumpGallery(tester);

    final light = Theme.of(tester.element(find.text('Light')));
    final dark = Theme.of(tester.element(find.text('Dark')));
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
  });

  testWidgets('shows a long Thai title without overflowing', (tester) async {
    await _pumpGallery(tester);

    expect(tester.takeException(), isNull);
    expect(find.textContaining('ฆาตกรรมกลางกรุง'), findsNWidgets(2));
  });
}
