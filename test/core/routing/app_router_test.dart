import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/design_system/gallery/dev_gallery_page.dart';
import 'package:book_shelved/features/add_book/add_book_page.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/spine_photo/spine_capture_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

Future<void> _pumpAppAt(WidgetTester tester, String location) async {
  await tester.pumpWidget(App(repositories: AppDependencies().providers));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(PilePage))).go(location);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('/book/:id shows the detail page for that book', (tester) async {
    await _pumpAppAt(tester, '/book/42');

    final page = tester.widget<BookDetailPage>(find.byType(BookDetailPage));
    expect(page.bookId, '42');
  });

  testWidgets('/add opens add book in a bottom sheet over the pile', (
    tester,
  ) async {
    await _pumpAppAt(tester, '/add');

    expect(find.byType(AddBookPage), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(AddBookPage),
        matching: find.byType(BottomSheet),
      ),
      findsOneWidget,
    );
    expect(find.byType(PilePage, skipOffstage: false), findsOneWidget);
  });

  testWidgets('closing the add book sheet returns to the pile', (tester) async {
    await _pumpAppAt(tester, '/add');

    Navigator.of(tester.element(find.byType(AddBookPage))).pop();
    await tester.pumpAndSettle();

    expect(find.byType(AddBookPage), findsNothing);
    expect(find.byType(PilePage), findsOneWidget);
  });

  testWidgets('/spine opens the spine camera', (tester) async {
    await _pumpAppAt(tester, '/');
    GoRouter.of(tester.element(find.byType(PilePage))).go('/spine');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(SpineCapturePage), findsOneWidget);
  });

  testWidgets('/dev/gallery shows the design system gallery', (tester) async {
    await _pumpAppAt(tester, '/dev/gallery');

    expect(find.byType(DevGalleryPage), findsOneWidget);
  });
}
