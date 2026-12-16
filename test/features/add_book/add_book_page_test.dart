import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_page.dart';
import 'package:book_shelved/features/add_book/scan/camera_isbn_scanner.dart';
import 'package:book_shelved/features/add_book/widgets/kind_choice.dart';
import 'package:book_shelved/features/add_book/widgets/manual_step.dart';
import 'package:book_shelved/features/add_book/widgets/purchase_fields.dart';
import 'package:book_shelved/features/add_book/widgets/save_button.dart';
import 'package:book_shelved/features/add_book/widgets/search_step.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _dune = CatalogBook(
  googleBooksId: 'gb-dune',
  title: 'Dune',
  authors: ['Frank Herbert'],
  pageCount: 412,
  isbn: '9780441172719',
);
const _piranesi = CatalogBook(
  googleBooksId: 'gb-piranesi',
  title: 'Piranesi',
  authors: ['Susanna Clarke'],
);
const _openSheet = Key('open-add-book');
const _fakeScan = Key('fake-scan');
const _afterDebounce = Duration(milliseconds: 350);

Widget _fakeScanner(ValueChanged<String> onIsbn, VoidCallback onTypeInstead) =>
    Center(
      child: TextButton(
        key: _fakeScan,
        onPressed: () => onIsbn('9780441172719'),
        child: const Text('barcode'),
      ),
    );

Widget _deniedScanner(ValueChanged<String> onIsbn, VoidCallback typeInstead) =>
    ScannerProblem(permissionDenied: true, onTypeInstead: typeInstead);

void main() {
  late AppDependencies deps;
  late List<Object?> sheetResults;

  setUp(() {
    deps = AppDependencies();
    sheetResults = [];
  });

  Future<void> openSheet(
    WidgetTester tester, {
    IsbnScannerBuilder scanner = _fakeScanner,
    Locale locale = const Locale('en'),
  }) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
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
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: _openSheet,
                  onPressed: () async {
                    sheetResults.add(
                      await showModalBottomSheet<Object?>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => AddBookPage(scanner: scanner),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(_openSheet));
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byKey(SearchStep.fieldKey), query);
    await tester.pump(_afterDebounce);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(SaveButton.buttonKey));
    await tester.tap(find.byKey(SaveButton.buttonKey));
    await tester.pumpAndSettle();
  }

  DateTime today() => DateUtils.dateOnly(DateTime.now());

  testWidgets('opens on search with a field and a Scan ISBN button', (
    tester,
  ) async {
    await openSheet(tester);

    expect(find.text('Add a book'), findsOneWidget);
    expect(find.byKey(SearchStep.fieldKey), findsOneWidget);
    expect(find.text('Scan ISBN'), findsOneWidget);
    expect(
      find.text('Search Google Books, or scan the barcode on the back cover.'),
      findsOneWidget,
    );
  });

  testWidgets('search → confirm → save adds the book and closes the sheet', (
    tester,
  ) async {
    when(() => deps.catalog.search('dune'))
        .thenAnswer((_) async => [_dune, _piranesi]);
    await openSheet(tester);

    await search(tester, 'dune');
    expect(find.text('Frank Herbert · 412 pages'), findsOneWidget);
    await tester.tap(find.text('Dune'));
    await tester.pumpAndSettle();

    expect(find.text('Add to your pile'), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('Main'), findsOneWidget);
    await tester.enterText(find.byKey(PurchaseFields.priceKey), '350');
    await save(tester);

    expect(
      deps.savedBook,
      NewBook(
        title: 'Dune',
        authors: const ['Frank Herbert'],
        pileId: Pile.defaultId,
        pageCount: 412,
        isbn: '9780441172719',
        googleBooksId: 'gb-dune',
        pricePaid: 350,
        purchasedAt: today(),
      ),
    );
    expect(find.byType(AddBookPage), findsNothing);
    expect(sheetResults.single, isA<Book>());
    verify(() => deps.spineColors.ensureSpineColor(any())).called(1);
  });

  testWidgets('Want it adds a wanted book with no price or date', (
    tester,
  ) async {
    when(deps.piles.watchPiles)
        .thenAnswer((_) => Stream.value([mainPile, wishlistPile]));
    when(() => deps.catalog.search('dune')).thenAnswer((_) async => [_dune]);
    await openSheet(tester);

    await search(tester, 'dune');
    await tester.tap(find.text('Dune'));
    await tester.pumpAndSettle();
    expect(find.byKey(PurchaseFields.priceKey), findsOneWidget);

    await tester.tap(find.byKey(KindChoice.wantedKey));
    await tester.pumpAndSettle();

    expect(find.byKey(PurchaseFields.priceKey), findsNothing);
    expect(find.byKey(PurchaseFields.dateKey), findsNothing);
    expect(find.text('Wishlist'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(KindChoice.wantedKey)),
      isSemantics(isSelected: true, isInMutuallyExclusiveGroup: true),
    );
    await save(tester);

    final book = deps.savedBook;
    expect(book.pileId, Pile.defaultWishId);
    expect(book.pricePaid, isNull);
    expect(book.purchasedAt, isNull);
  });

  testWidgets('shows a spinner while searching', (tester) async {
    when(() => deps.catalog.search(any())).thenAnswer(
      (_) => Future.delayed(const Duration(seconds: 1), () => [_dune]),
    );
    await openSheet(tester);

    await tester.enterText(find.byKey(SearchStep.fieldKey), 'dune');
    await tester.pump(_afterDebounce);
    await tester.pump();

    expect(find.bySemanticsLabel('Searching…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('an empty search offers to add the book by hand', (tester) async {
    await openSheet(tester);

    await search(tester, 'หนังสือไทยเล่มหายาก');
    expect(find.text('Nothing matches “หนังสือไทยเล่มหายาก”.'), findsOneWidget);
    await tester.tap(find.text('Add “หนังสือไทยเล่มหายาก” manually'));
    await tester.pumpAndSettle();

    expect(find.text('Add manually'), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(ManualStep.titleKey),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'หนังสือไทยเล่มหายาก',
    );
    await save(tester);
    expect(deps.savedBook.title, 'หนังสือไทยเล่มหายาก');
  });

  testWidgets('a failed search can be retried', (tester) async {
    var calls = 0;
    when(() => deps.catalog.search(any())).thenAnswer((_) async {
      if (calls++ == 0) throw const CatalogException('offline');
      return [_dune];
    });
    await openSheet(tester);

    await search(tester, 'dune');
    expect(find.text("Couldn't reach Google Books."), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump(_afterDebounce);
    await tester.pumpAndSettle();

    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('back from confirm returns to the search results', (
    tester,
  ) async {
    when(() => deps.catalog.search(any())).thenAnswer((_) async => [_dune]);
    await openSheet(tester);
    await search(tester, 'dune');
    await tester.tap(find.text('Dune'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Add a book'), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('system back from a step goes back a step, not out', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(AddBookPage), findsOneWidget);
    expect(find.text('Add a book'), findsOneWidget);
  });

  group('manual entry', () {
    testWidgets('needs a title before it saves', (tester) async {
      await openSheet(tester);
      await tester.tap(find.text('Add manually'));
      await tester.pumpAndSettle();

      await save(tester);
      expect(find.text('Give the book a title.'), findsOneWidget);
      verifyNever(() => deps.books.addBook(any()));

      await tester.enterText(find.byKey(ManualStep.titleKey), 'Zine #3');
      await tester.pump();
      expect(find.text('Give the book a title.'), findsNothing);
      await tester.enterText(find.byKey(ManualStep.authorKey), 'A, B');
      await tester.enterText(find.byKey(ManualStep.pagesKey), '48');
      await save(tester);

      final book = deps.savedBook;
      expect(book.title, 'Zine #3');
      expect(book.authors, ['A', 'B']);
      expect(book.pageCount, 48);
      expect(book.purchasedAt, today());
      expect(find.byType(AddBookPage), findsNothing);
    });

    testWidgets('adds a cover photo from the camera', (tester) async {
      when(() => deps.covers.pick(CoverPhotoSource.camera))
          .thenAnswer((_) async => '/docs/covers/a.jpg');
      await openSheet(tester);
      await tester.tap(find.text('Add manually'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ManualStep.titleKey), 'Zine');

      await tester.tap(find.byKey(ManualStep.coverKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();
      await save(tester);

      expect(deps.savedBook.coverPath, '/docs/covers/a.jpg');
    });

    testWidgets('explains when camera access is denied', (tester) async {
      when(() => deps.covers.pick(CoverPhotoSource.camera)).thenAnswer(
        (_) async =>
            throw const CoverPhotoAccessDenied(CoverPhotoSource.camera),
      );
      await openSheet(tester);
      await tester.tap(find.text('Add manually'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ManualStep.coverKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Camera access is off. Turn it on in Settings to take a cover photo.',
        ),
        findsOneWidget,
      );
    });
  });

  group('scan', () {
    testWidgets('a found ISBN goes to confirm', (tester) async {
      when(() => deps.catalog.lookupIsbn('9780441172719'))
          .thenAnswer((_) async => [_dune]);
      await openSheet(tester);

      await tester.tap(find.byKey(SearchStep.scanKey));
      await tester.pumpAndSettle();
      expect(
        find.text('Point the camera at the barcode on the back cover.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(_fakeScan));
      await tester.pumpAndSettle();

      expect(find.text('Add to your pile'), findsOneWidget);
      expect(find.text('Dune'), findsOneWidget);
    });

    testWidgets('an unknown ISBN opens manual entry with it filled in', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.tap(find.byKey(SearchStep.scanKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_fakeScan));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No book found for ISBN 9780441172719. Fill in the rest yourself.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(ManualStep.isbnKey),
          matching: find.text('9780441172719'),
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(ManualStep.titleKey), 'Rare book');
      await save(tester);
      expect(deps.savedBook.isbn, '9780441172719');
    });

    testWidgets('a failed lookup can be retried', (tester) async {
      var calls = 0;
      when(() => deps.catalog.lookupIsbn(any())).thenAnswer((_) async {
        if (calls++ == 0) throw const CatalogException('offline');
        return [_dune];
      });
      await openSheet(tester);
      await tester.tap(find.byKey(SearchStep.scanKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_fakeScan));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't look up 9780441172719."), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Add to your pile'), findsOneWidget);
    });

    testWidgets('camera permission denied offers typing the book in', (
      tester,
    ) async {
      await openSheet(tester, scanner: _deniedScanner);
      await tester.tap(find.byKey(SearchStep.scanKey));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Camera access is off. Allow it in Settings, '
          'or type the book in yourself.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Type it in instead').first);
      await tester.pumpAndSettle();

      expect(find.byKey(ManualStep.titleKey), findsOneWidget);
    });
  });

  testWidgets('a failed save keeps the sheet open and says so', (tester) async {
    when(() => deps.books.addBook(any()))
        .thenAnswer((_) async => throw Exception('disk full'));
    await openSheet(tester);
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ManualStep.titleKey), 'Dune');

    await save(tester);

    expect(find.text("Couldn't save the book. Try again."), findsOneWidget);
    expect(find.byType(AddBookPage), findsOneWidget);
  });

  testWidgets('speaks Thai', (tester) async {
    await openSheet(tester, locale: const Locale('th'));

    expect(find.text('เพิ่มหนังสือ'), findsOneWidget);
    expect(find.text('สแกน ISBN'), findsOneWidget);
  });

  testWidgets('the save button says it goes onto the pile', (tester) async {
    await openSheet(tester);
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(SaveButton.buttonKey),
        matching: find.text('Onto the pile'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the save button speaks Thai too', (tester) async {
    await openSheet(tester, locale: const Locale('th'));
    await tester.tap(find.text('กรอกเอง'));
    await tester.pumpAndSettle();

    expect(find.text('ลงกอง'), findsOneWidget);
  });
}
