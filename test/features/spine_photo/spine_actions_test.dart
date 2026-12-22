import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/spine_photo/widgets/spine_actions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('coming back from the camera leaves the keyboard closed', (
    tester,
  ) async {
    String? taken;
    final field = FocusNode();
    addTearDown(field.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Column(
              children: [
                TextField(focusNode: field),
                SpineActions(photo: null, onChanged: (name) => taken = name),
              ],
            ),
          ),
        ),
        GoRoute(
          path: '/spine',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop('spine.png'),
              child: const Text('use'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(field.hasFocus, isTrue);

    await tester.tap(find.text('Photograph the spine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('use'));
    await tester.pumpAndSettle();

    expect(taken, 'spine.png');
    expect(field.hasFocus, isFalse);
  });
}
