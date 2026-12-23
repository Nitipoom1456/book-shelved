import 'dart:io';

import 'package:book_shelved/bootstrap.dart';
import 'package:book_shelved/core/data/demo/demo_library.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/themes/prefs_theme_store.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:drift/native.dart';
import 'package:flutter_driver/flutter_driver.dart'
    show Timeline, TimelineSummary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _pileSize = 100;
const _theme = String.fromEnvironment('THEME');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('performance traces', (tester) async {
    Future<void> wait(int milliseconds) async {
      await Future<void>.delayed(Duration(milliseconds: milliseconds));
      await tester.pump();
    }

    Future<void> trace(String name, Future<void> Function() action) async {
      debugPrint('perf: $name');
      final timeline = await binding.traceTimeline(action);
      (binding.reportData ??= {})[name] = TimelineSummary.summarize(
        Timeline.fromJson(timeline.toJson()),
      ).summaryJson;
    }

    Finder spine() {
      final spines = find.byType(PileSpine).hitTestable();
      return spines.at(spines.evaluate().length ~/ 2);
    }

    final database = AppDatabase(NativeDatabase.memory());
    final books = DriftBookRepository(database);
    for (var i = 0; i < _pileSize; i++) {
      await books.addBook(demoLibrary[i % demoLibrary.length].book);
    }
    final documents = Directory.systemTemp.createTempSync('documents');
    if (_theme.isNotEmpty) {
      final themes = await PrefsThemeStore.load(documents: documents);
      await themes.setThemeId(_theme);
    }
    await bootstrap(
      database: database,
      seedDemoData: false,
      spineFolder: Directory.systemTemp.createTempSync('spines'),
      documents: documents,
    );
    await wait(3000);
    if (find.text('Not now').evaluate().isNotEmpty) {
      await tester.tap(find.text('Not now'));
      await wait(1500);
    }

    await trace('pile_scroll', () async {
      for (var i = 0; i < 4; i++) {
        await tester.fling(
          find.byKey(PileView.scrollKey),
          const Offset(0, -600),
          2500,
        );
        await wait(1200);
        await tester.fling(
          find.byKey(PileView.scrollKey),
          const Offset(0, 600),
          2500,
        );
        await wait(1200);
      }
    });

    await trace('focus_line', () async {
      for (var i = 0; i < 3; i++) {
        await tester.timedDrag(
          spine(),
          const Offset(0, -300),
          const Duration(seconds: 2),
        );
        await wait(800);
        await tester.timedDrag(
          spine(),
          const Offset(0, 300),
          const Duration(seconds: 2),
        );
        await wait(800);
      }
    });

    await trace('hero_to_detail', () async {
      for (var i = 0; i < 3; i++) {
        await tester.tap(spine());
        await wait(1500);
        await tester.binding.handlePopRoute();
        await wait(1500);
      }
    });

    await tester.tap(spine());
    await wait(1500);
    await trace('detail_scroll', () async {
      final list = find
          .descendant(
            of: find.byType(BookDetailPage),
            matching: find.byType(Scrollable),
          )
          .first;
      for (var i = 0; i < 3; i++) {
        await tester.fling(list, const Offset(0, -400), 2000);
        await wait(1000);
        await tester.fling(list, const Offset(0, 400), 2000);
        await wait(1000);
      }
    });
    await tester.binding.handlePopRoute();
    await wait(1500);

    await trace('drag_to_desk', () async {
      for (var i = 0; i < 2; i++) {
        final from = tester.getCenter(spine());
        final gesture = await tester.startGesture(from);
        await wait(700);
        final to = tester.getCenter(find.byType(Desk));
        for (var step = 1; step <= 12; step++) {
          await gesture.moveTo(Offset.lerp(from, to, step / 12)!);
          await wait(16);
        }
        await gesture.up();
        await wait(1500);
      }
    });

    final onScreen = find.byType(PileSpine).hitTestable().evaluate().length;
    debugPrint('perf: $onScreen spines on screen');
    await trace('smash', () async {
      await tester.tap(find.text('Smash'));
      await wait(4000);
    });
    final glass = GlassQualityScope.of(tester.element(find.byType(PilePage)));
    debugPrint('perf: glass ${glass.name}');
  });
}
