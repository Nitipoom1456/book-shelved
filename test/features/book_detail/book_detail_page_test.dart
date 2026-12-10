import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/book_detail/widgets/review_section.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _phone = Size(393, 852);

Book _book({
  BookStatus status = BookStatus.dong,
  String title = 'Dune',
  List<String> authors = const ['Frank Herbert'],
  int? pageCount = 412,
  double? pricePaid = 350,
  DateTime? purchasedAt,
  DateTime? startedAt,
  DateTime? finishedAt,
  int? rating,
  String? notes,
  int? spineColor = 0xFF3F4A6B,
}) => Book(
  id: 'dune',
  title: title,
  authors: authors,
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime.now().subtract(const Duration(days: 3)),
  pageCount: pageCount,
  pricePaid: pricePaid,
  purchasedAt:
      purchasedAt ?? DateTime.now().subtract(const Duration(days: 215)),
  startedAt: startedAt,
  finishedAt: finishedAt,
  rating: rating,
  notes: notes,
  spineColor: spineColor,
);

void main() {
  late AppDependencies deps;
  late StreamController<Book?> book;
  late StreamController<List<Book>> desk;

  setUpAll(() => registerFallbackValue(BookStatus.dong));

  setUp(() {
    deps = AppDependencies();
    book = StreamController<Book?>.broadcast();
    desk = StreamController<List<Book>>.broadcast();
    when(() => deps.books.watchBook('dune')).thenAnswer((_) => book.stream);
    when(deps.books.watchDesk).thenAnswer((_) => desk.stream);
  });

  tearDown(() async {
    await book.close();
    await desk.close();
  });

  Future<void> pumpDetail(
    WidgetTester tester, {
    Book? initial,
    Locale locale = const Locale('en'),
  }) async {
    tester.view
      ..physicalSize = _phone * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BookDetailPage(bookId: 'dune', initial: initial),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  group('content', () {
    testWidgets('shows the book, how long it waited, and what it cost', (
      tester,
    ) async {
      await pumpDetail(tester, initial: _book());

      expect(find.text('Dune'), findsWidgets);
      expect(find.text('Frank Herbert · 412 pages'), findsOneWidget);
      expect(find.text('215'), findsOneWidget);
      expect(find.text('days in the pile'), findsOneWidget);
      expect(find.text('PAID'), findsOneWidget);
      expect(find.text('฿350'), findsOneWidget);
      expect(find.text('BOUGHT'), findsOneWidget);
      expect(find.byType(BookCover), findsOneWidget);
    });

    testWidgets('reads the big number as a sentence', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpDetail(tester, initial: _book());

      expect(find.bySemanticsLabel('In the pile for 215 days'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('works with no cover, no price and no page count', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        initial: Book(
          id: 'dune',
          title: 'สี่แผ่นดิน',
          authors: const [],
          status: BookStatus.dong,
          pileId: Pile.defaultId,
          addedAt: DateTime.now(),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(BookCover),
          matching: find.text('สี่แผ่นดิน'),
        ),
        findsOneWidget,
      );
      expect(find.text('0'), findsOneWidget);
      expect(find.text('PAID'), findsNothing);
      expect(find.text('ADDED'), findsOneWidget);
    });

    testWidgets('sits on glass tinted with the spine color', (tester) async {
      await pumpDetail(tester, initial: _book());

      final glass = tester.widget<GlassSurface>(find.byType(GlassSurface));
      expect(glass.tint, SpineColors.of(_book()));
      expect(glass.edge, isFalse);
    });

    testWidgets('loads the book when it was not handed over', (tester) async {
      await pumpDetail(tester);
      expect(find.byType(BookCover), findsNothing);

      book.add(_book());
      await tester.pumpAndSettle();

      expect(find.text('215'), findsOneWidget);
    });

    testWidgets('says so when the book is gone', (tester) async {
      await pumpDetail(tester);

      book.add(null);
      await tester.pumpAndSettle();

      expect(find.text("This book isn't here anymore."), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
    });

    testWidgets('speaks Thai', (tester) async {
      await pumpDetail(
        tester,
        initial: _book(title: 'สี่แผ่นดิน'),
        locale: const Locale('th'),
      );

      expect(find.text('วันที่ดองไว้'), findsOneWidget);
      expect(find.text('เริ่มอ่าน'), findsOneWidget);
      expect(find.text('ราคาที่จ่าย'), findsOneWidget);
      expect(find.text('สี่แผ่นดิน'), findsWidgets);
    });
  });

  group('a book in the pile', () {
    testWidgets('start reading moves it to the desk', (tester) async {
      when(() => deps.books.changeStatus('dune', BookStatus.reading))
          .thenAnswer((_) async => _book(status: BookStatus.reading));
      await pumpDetail(tester, initial: _book());

      await tester.tap(find.text('Start reading'));
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('dune', BookStatus.reading))
          .called(1);
      expect(find.text('Finished it'), findsOneWidget);
    });

    testWidgets('cannot start when the desk is full, and says why', (
      tester,
    ) async {
      await pumpDetail(tester, initial: _book());

      desk.add(List.filled(deskCapacity, _book(status: BookStatus.reading)));
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Start reading'),
      );
      expect(button.onPressed, isNull);
      expect(
        find.text('Your desk holds 3 books. Finish one or put it back first.'),
        findsOneWidget,
      );
    });

    testWidgets('shows a message when the desk filled up meanwhile', (
      tester,
    ) async {
      when(() => deps.books.changeStatus('dune', BookStatus.reading))
          .thenThrow(const DeskFull());
      await pumpDetail(tester, initial: _book());

      await tester.tap(find.text('Start reading'));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.textContaining('Your desk holds 3 books'),
        ),
        findsOneWidget,
      );
    });
  });

  group('a book being read', () {
    Book reading() => _book(
      status: BookStatus.reading,
      startedAt: DateTime.now().subtract(const Duration(days: 2)),
    );

    testWidgets('can be finished', (tester) async {
      when(() => deps.books.changeStatus('dune', BookStatus.finished))
          .thenAnswer((_) async => _book(status: BookStatus.finished));
      await pumpDetail(tester, initial: reading());

      expect(find.text('days it waited'), findsOneWidget);
      expect(find.textContaining('On your desk since'), findsOneWidget);
      await tester.tap(find.text('Finished it'));
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('dune', BookStatus.finished))
          .called(1);
      expect(find.byType(ReviewSection), findsOneWidget);
    });

    testWidgets('can be given up on', (tester) async {
      when(() => deps.books.changeStatus('dune', BookStatus.dnf))
          .thenAnswer((_) async => _book(status: BookStatus.dnf));
      await pumpDetail(tester, initial: reading());

      await tester.tap(find.text('Give up (DNF)'));
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('dune', BookStatus.dnf)).called(1);
      expect(find.textContaining('Gave up'), findsOneWidget);
      expect(find.byType(ReviewSection), findsNothing);
    });
  });

  group('a finished book', () {
    Book finished({int? rating, String? notes}) => _book(
      status: BookStatus.finished,
      finishedAt: DateTime.now(),
      rating: rating,
      notes: notes,
    );

    testWidgets('can be rated', (tester) async {
      when(() => deps.books.rate('dune', 4))
          .thenAnswer((_) async => finished(rating: 4));
      await pumpDetail(tester, initial: finished());

      await tester.tap(find.byTooltip('4 stars'));
      await tester.pumpAndSettle();

      verify(() => deps.books.rate('dune', 4)).called(1);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
      expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);
    });

    testWidgets('saves notes when the field loses focus', (tester) async {
      when(() => deps.books.saveNotes('dune', 'อ่านสนุกมาก'))
          .thenAnswer((_) async => finished(notes: 'อ่านสนุกมาก'));
      await pumpDetail(tester, initial: finished());

      await tester.enterText(find.byType(TextField), 'อ่านสนุกมาก');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();

      verify(() => deps.books.saveNotes('dune', 'อ่านสนุกมาก')).called(1);
      await unmount(tester);
      verifyNever(() => deps.books.saveNotes(any(), any()));
    });

    testWidgets('saves notes that are still being typed on the way out', (
      tester,
    ) async {
      when(() => deps.books.saveNotes('dune', 'Half a thought'))
          .thenAnswer((_) async => finished(notes: 'Half a thought'));
      await pumpDetail(tester, initial: finished());

      await tester.enterText(find.byType(TextField), 'Half a thought');
      await unmount(tester);

      verify(() => deps.books.saveNotes('dune', 'Half a thought')).called(1);
    });
  });
}
