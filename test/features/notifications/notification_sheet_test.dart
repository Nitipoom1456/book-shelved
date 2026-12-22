import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/notifications/notification_sheet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Anuphan')
      ..addFont(rootBundle.load('assets/fonts/Anuphan.ttf'));
    await font.load();
  });

  Future<RenderParagraph> turnOnLabel(
    WidgetTester tester, {
    required double width,
    required Locale locale,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: AppDependencies().providers,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: NotificationSheet()),
        ),
      ),
    );
    return tester.renderObject(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byType(RichText),
      ),
    );
  }

  int linesOf(RenderParagraph label) => label
      .getBoxesForSelection(
        TextSelection(
          baseOffset: 0,
          extentOffset: label.text.toPlainText().length,
        ),
      )
      .map((box) => box.top)
      .toSet()
      .length;

  for (final locale in AppLocalizations.supportedLocales) {
    for (final width in [375.0, 402.0]) {
      testWidgets('the main label is on one line at $width wide in $locale', (
        tester,
      ) async {
        final label = await turnOnLabel(tester, width: width, locale: locale);

        expect(linesOf(label), 1);
      });
    }

    testWidgets('the main label is centred when it wraps in $locale', (
      tester,
    ) async {
      final label = await turnOnLabel(
        tester,
        width: 320,
        locale: locale,
        textScale: 2,
      );

      expect(label.textAlign, TextAlign.center);
      expect(tester.takeException(), isNull);
    });
  }
}
