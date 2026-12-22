import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/buy_online/store_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

final _book = Book(
  id: 'b',
  title: 'สี่แผ่นดิน',
  authors: const ['คึกฤทธิ์ ปราโมช'],
  status: BookStatus.finished,
  pileId: 'main',
  addedAt: DateTime.utc(2026),
);

void main() {
  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('landscape', const Size(844, 390)),
  ]) {
    testWidgets('the sheet fits large Thai text on a $name', (tester) async {
      tester.view
        ..physicalSize = size * 3
        ..devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final deps = AppDependencies();
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: deps.providers,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('th'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showBuyOnlineSheet(context, _book),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final shopee = find.widgetWithText(ListTile, 'Shopee');
      await tester.ensureVisible(shopee);
      await tester.pumpAndSettle();
      await tester.tap(shopee);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(deps.stores.opened.single.queryParameters, {
        'keyword': 'สี่แผ่นดิน คึกฤทธิ์ ปราโมช',
      });
    });
  }
}
