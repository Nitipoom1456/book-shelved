import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
  'hKmMIQAAAABJRU5ErkJggg==',
);

String _coverFile() {
  final directory = Directory.systemTemp.createTempSync('cover');
  addTearDown(() => directory.deleteSync(recursive: true));
  return (File('${directory.path}/cover.png')..writeAsBytesSync(_png)).path;
}

Widget _thumbnail(String path) => MaterialApp(
  theme: AppTheme.light(),
  home: Center(
    child: CoverThumbnail(
      seed: 'book',
      width: AppSizes.deskCover,
      coverPath: path,
    ),
  ),
);

double _coverOpacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

Future<void> _decode(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
    if (_coverOpacity(tester) == 1) return;
  }
}

void main() {
  testWidgets('a late cover fades in over its placeholder', (tester) async {
    await tester.pumpWidget(_thumbnail(_coverFile()));

    expect(_coverOpacity(tester), 0);
    expect(find.byType(ColoredBox), findsWidgets);

    await _decode(tester);
    expect(_coverOpacity(tester), 1);

    final fade = find.descendant(
      of: find.byType(AnimatedOpacity),
      matching: find.byType(FadeTransition),
    );
    expect(tester.widget<FadeTransition>(fade).opacity.value, lessThan(1));
    await tester.pump(AppMotion.coverFade);
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
  });

  testWidgets('a precached cover shows at once, without a fade', (
    tester,
  ) async {
    final path = _coverFile();
    await tester.pumpWidget(_thumbnail(path));
    await _decode(tester);
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpWidget(_thumbnail(path));

    expect(find.byType(AnimatedOpacity), findsNothing);
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('precache loads the same image the thumbnail shows', (
    tester,
  ) async {
    final path = _coverFile();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => CoverThumbnail.precache(
              context,
              width: AppSizes.deskCover,
              coverPath: path,
            ),
            child: const Text('precache'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('precache'));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }

    await tester.pumpWidget(_thumbnail(path));

    expect(find.byType(AnimatedOpacity), findsNothing);
  });
}
