import 'package:book_shelved/app.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_dependencies.dart';

Future<void> _openBookDetail(WidgetTester tester) async {
  await tester.pumpWidget(App(repositories: AppDependencies().providers));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(PilePage))).go('/book/42');
  await tester.pumpAndSettle();
  expect(find.byType(BookDetailPage), findsOneWidget);
}

void main() {
  testWidgets('swiping from the left edge goes back on iOS', (tester) async {
    await _openBookDetail(tester);

    await tester.dragFrom(const Offset(4, 300), const Offset(500, 0));
    await tester.pumpAndSettle();

    expect(find.byType(BookDetailPage), findsNothing);
    expect(find.byType(PilePage), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Android uses predictive back page transitions', (tester) async {
    await _openBookDetail(tester);

    final theme = Theme.of(tester.element(find.byType(BookDetailPage)));
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<PredictiveBackPageTransitionsBuilder>(),
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('the system back button goes back on Android', (tester) async {
    await _openBookDetail(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(BookDetailPage), findsNothing);
    expect(find.byType(PilePage), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
