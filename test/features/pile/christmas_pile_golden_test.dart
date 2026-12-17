import 'dart:io';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

final bool _goldensOnlyOnLinux = !Platform.isLinux;

void main() {
  setUpAll(() => registerFallbackValue(BookStatus.dong));

  Future<void> pumpStill(WidgetTester tester, List<Book> pile) async {
    final deps = AppDependencies();
    await tester.runAsync(AppTheme.christmas.background.prepare);
    await pumpPilePage(
      tester,
      deps,
      pile: pile,
      theme: AppTheme.christmas.data(Brightness.dark),
      disableAnimations: true,
    );
    if (pile.isNotEmpty) {
      await deps.books.changeStatus(pile.first.id, BookStatus.reading);
    }
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('a still Christmas pile', skip: _goldensOnlyOnLinux, (
    tester,
  ) async {
    await pumpStill(tester, pileBooks(7));

    await expectLater(
      find.byType(PilePage),
      matchesGoldenFile('goldens/christmas_pile.png'),
    );
  });

  testWidgets('a still, empty Christmas pile', skip: _goldensOnlyOnLinux, (
    tester,
  ) async {
    await pumpStill(tester, const []);

    await expectLater(
      find.byType(PilePage),
      matchesGoldenFile('goldens/christmas_empty_pile.png'),
    );
  });
}
