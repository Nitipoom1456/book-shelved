import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/spine_photo/spine_camera.dart';
import 'package:book_shelved/features/spine_photo/spine_capture_page.dart';
import 'package:book_shelved/features/spine_photo/widgets/corner_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';
import 'spine_photo_kit.dart';

void main() {
  late AppDependencies deps;
  late FakeSpineCamera camera;
  late List<String?> results;

  setUp(() {
    deps = AppDependencies();
    camera = FakeSpineCamera();
    results = [];
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => SpineCapturePage(camera: () => camera),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> shoot(WidgetTester tester, Finder until) async {
    await tester.tap(find.byKey(SpineCapturePage.shutterKey));
    for (var i = 0; i < 100 && until.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> tapAndWait(WidgetTester tester, Finder button, Finder until) =>
      tester.tap(button).then((_) async {
        for (var i = 0; i < 100 && until.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 300));
      });

  testWidgets('a photo is cropped, accepted and handed back', (tester) async {
    camera.photo = (await tester.runAsync(() => pngOf(shelfPhoto())))!;
    await open(tester);
    expect(find.text('Keep the spine inside the frame'), findsOneWidget);

    await shoot(tester, find.text('Got the spine'));
    expect(find.text('Got the spine'), findsOneWidget);
    await tapAndWait(tester, find.text('Use this photo'), find.text('open'));
    await tester.pumpAndSettle();

    expect(results, ['spine-0.png']);
  });

  testWidgets('corners can be dragged when no spine is found', (tester) async {
    camera.photo = (await tester.runAsync(
      () => pngOf(shelfPhoto(spine: null)),
    ))!;
    await open(tester);
    await shoot(tester, find.byType(CornerEditor));

    final corner = find.byKey(CornerEditor.cornerKey(0));
    final before = tester.getCenter(corner);
    await tester.drag(corner, const Offset(4, 60));
    await tester.pump();
    expect(tester.getCenter(corner).dy, greaterThan(before.dy + 20));

    await tapAndWait(tester, find.text('Crop'), find.text('Got the spine'));
    expect(find.text('Got the spine'), findsOneWidget);
  });

  testWidgets('retake opens the camera again', (tester) async {
    camera.photo = (await tester.runAsync(() => pngOf(shelfPhoto())))!;
    await open(tester);
    await shoot(tester, find.text('Retake'));

    await tester.tap(find.text('Retake'));
    await tester.pumpAndSettle();

    expect(camera.opened, 2);
    expect(find.byKey(SpineCapturePage.shutterKey), findsOneWidget);
  });

  testWidgets('without camera access it explains and can be skipped', (
    tester,
  ) async {
    camera.openError = const SpineCameraDenied();
    await open(tester);

    expect(find.textContaining('Camera access is off'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  testWidgets('fits a small phone in Thai', (tester) async {
    camera.photo = (await tester.runAsync(() => pngOf(shelfPhoto())))!;
    await open(tester, size: const Size(320, 568), locale: const Locale('th'));
    expect(find.text('ให้สันหนังสืออยู่ในกรอบ'), findsOneWidget);
    await shoot(tester, find.text('ได้สันแล้ว'));

    expect(find.text('ใช้รูปนี้'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits landscape', (tester) async {
    camera.photo = (await tester.runAsync(
      () => pngOf(shelfPhoto(spine: null)),
    ))!;
    await open(tester, size: const Size(844, 390));
    await shoot(tester, find.byType(CornerEditor));

    expect(find.byType(CornerEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
