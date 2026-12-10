import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/scan/camera_isbn_scanner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  required bool permissionDenied,
  required VoidCallback onTypeInstead,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: ScannerProblem(
      permissionDenied: permissionDenied,
      onTypeInstead: onTypeInstead,
    ),
  ),
);

void main() {
  testWidgets('explains a denied camera and offers typing instead', (
    tester,
  ) async {
    var typed = 0;
    await _pump(tester, permissionDenied: true, onTypeInstead: () => typed++);

    expect(
      find.text(
        'Camera access is off. Allow it in Settings, '
        'or type the book in yourself.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Type it in instead'));
    expect(typed, 1);
  });

  testWidgets('says the camera is unavailable for other errors', (
    tester,
  ) async {
    await _pump(tester, permissionDenied: false, onTypeInstead: () {});

    expect(find.text("The camera isn't available right now."), findsOneWidget);
    expect(find.text('Type it in instead'), findsOneWidget);
  });
}
