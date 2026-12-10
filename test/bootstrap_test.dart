import 'package:book_shelved/app.dart';
import 'package:book_shelved/bootstrap.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/google_books_catalog.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/covers/image_picker_cover_photo_store.dart';
import 'package:book_shelved/core/data/demo/demo_library.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() => database = AppDatabase(NativeDatabase.memory()));

  tearDown(() => database.close());

  Future<BookRepository> bootstrapAndReadBooks(
    WidgetTester tester, {
    required bool seedDemoData,
  }) async {
    await tester.runAsync(
      () => bootstrap(database: database, seedDemoData: seedDemoData),
    );
    await tester.pumpAndSettle();
    return tester.element(find.byType(PilePage)).read<BookRepository>();
  }

  testWidgets('bootstrap runs the App', (tester) async {
    await bootstrapAndReadBooks(tester, seedDemoData: false);

    expect(find.byType(App), findsOneWidget);
  });

  testWidgets('bootstrap provides the repositories and the book catalog', (
    tester,
  ) async {
    await bootstrapAndReadBooks(tester, seedDemoData: false);

    final context = tester.element(find.byType(PilePage));
    expect(context.read<BookRepository>(), isNotNull);
    expect(context.read<PileRepository>(), isNotNull);
    expect(context.read<BookCatalog>(), isA<GoogleBooksCatalog>());
    expect(context.read<SpineColorService>(), isNotNull);
    expect(context.read<CoverPhotoStore>(), isA<ImagePickerCoverPhotoStore>());
  });

  testWidgets('bootstrap seeds demo data when asked', (tester) async {
    final books = await bootstrapAndReadBooks(tester, seedDemoData: true);

    final count = await tester.runAsync(books.countBooks);
    expect(count, demoLibrary.length);
  });

  testWidgets('bootstrap leaves the library empty otherwise', (tester) async {
    final books = await bootstrapAndReadBooks(tester, seedDemoData: false);

    final count = await tester.runAsync(books.countBooks);
    expect(count, 0);
  });
}
