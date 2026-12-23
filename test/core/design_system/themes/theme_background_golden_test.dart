import 'dart:io';

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/theme_backdrop.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/custom_theme_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final bool _goldensOnlyOnLinux = !Platform.isLinux;
const _backdropKey = Key('golden-backdrop');

void main() {
  final snow = CustomThemeBuilder((_) async => null)
      .build(const CustomTheme(scene: ThemeScene.snow, paletteId: 'dusk'));
  for (final (name, theme) in [
    for (final theme in AppTheme.all) (theme.id, theme),
    ('snow', snow),
  ]) {
    testWidgets(name, skip: _goldensOnlyOnLinux, (tester) async {
      await tester.runAsync(theme.background.prepare);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme.data(Brightness.light),
          home: const Center(
            child: RepaintBoundary(
              key: _backdropKey,
              child: SizedBox(
                width: 195,
                height: 422,
                child: ThemeBackdrop(still: true),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await expectLater(
        find.byKey(_backdropKey),
        matchesGoldenFile('goldens/theme_background_$name.png'),
      );
    });
  }
}
