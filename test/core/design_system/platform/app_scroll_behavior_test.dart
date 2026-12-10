import 'package:book_shelved/app.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_dependencies.dart';

ScrollPhysics _appScrollPhysics(WidgetTester tester) {
  final context = tester.element(find.byType(PilePage));
  return ScrollConfiguration.of(context).getScrollPhysics(context);
}

Future<void> _pumpScrollableInApp(WidgetTester tester) async {
  await tester.pumpWidget(App(repositories: AppDependencies().providers));
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(PilePage));
  final behavior = ScrollConfiguration.of(context);
  await tester.pumpWidget(
    MaterialApp(
      scrollBehavior: behavior,
      home: ListView(children: [for (var i = 0; i < 50; i++) Text('$i')]),
    ),
  );
}

void main() {
  testWidgets('iOS scrolls with bouncing physics', (tester) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));
    await tester.pumpAndSettle();

    expect(_appScrollPhysics(tester), isA<BouncingScrollPhysics>());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Android scrolls with clamping physics', (tester) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));
    await tester.pumpAndSettle();

    expect(_appScrollPhysics(tester), isA<ClampingScrollPhysics>());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('Android stretches on overscroll instead of glowing', (
    tester,
  ) async {
    await _pumpScrollableInApp(tester);

    expect(find.byType(StretchingOverscrollIndicator), findsOneWidget);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('iOS shows no overscroll indicator', (tester) async {
    await _pumpScrollableInApp(tester);

    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
