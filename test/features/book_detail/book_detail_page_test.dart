import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/features/add_book/widgets/purchase_fields.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/book_detail/widgets/book_facts.dart';
import 'package:book_shelved/features/book_detail/widgets/bought_sheet.dart';
import 'package:book_shelved/features/book_detail/widgets/finish_sheet.dart';
import 'package:book_shelved/features/book_detail/widgets/review_section.dart';
import 'package:book_shelved/features/spine_photo/widgets/size_chips.dart';
import 'package:flutter/services.dart';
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
  List<BookRead> pastReads = const [],
  BookDimensions dimensions = BookDimensions.none,
  SizeClass? sizeClass,
  String? spinePhoto,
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
  pastReads: pastReads,
  dimensions: dimensions,
  sizeClass: sizeClass,
  spinePhoto: spinePhoto,
);

void main() {
  late AppDependencies deps;
  late StreamController<Book?> book;
  late StreamController<List<Book>> desk;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(DateTime(2026));
  });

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
    bool reduceMotion = false,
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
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

    testWidgets('a book read before says how many times', (tester) async {
      final once = [BookRead(finishedAt: DateTime(2025))];
      await pumpDetail(tester, initial: _book(pastReads: once));
      expect(
        find.text('Frank Herbert · 412 pages · Read once'),
        findsOneWidget,
      );
      await unmount(tester);

      await pumpDetail(
        tester,
        initial: _book(
          status: BookStatus.finished,
          startedAt: DateTime(2026),
          finishedAt: DateTime(2026, 2),
          pastReads: once,
        ),
        locale: const Locale('th'),
      );
      expect(find.textContaining('อ่านแล้ว 2 รอบ'), findsOneWidget);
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

      final glass = tester.widget<GlassSurface>(
        find.byType(GlassSurface).first,
      );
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

  group('a dnf book', () {
    Book dropped() => _book(
      status: BookStatus.dnf,
      startedAt: DateTime.now().subtract(const Duration(days: 9)),
      finishedAt: DateTime.now().subtract(const Duration(days: 2)),
    );

    testWidgets('can go back to the desk', (tester) async {
      when(() => deps.books.changeStatus('dune', BookStatus.reading))
          .thenAnswer((_) async => _book(status: BookStatus.reading));
      await pumpDetail(tester, initial: dropped());

      await tester.tap(find.text('Keep reading'));
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('dune', BookStatus.reading))
          .called(1);
    });

    testWidgets('can go back to its pile', (tester) async {
      when(() => deps.books.changeStatus('dune', BookStatus.dong))
          .thenAnswer((_) async => _book());
      await pumpDetail(tester, initial: dropped());

      await tester.tap(find.text('Back to the pile'));
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('dune', BookStatus.dong)).called(1);
    });

    testWidgets('waits for room on a full desk', (tester) async {
      await pumpDetail(tester, initial: dropped());
      desk.add([for (var i = 0; i < deskCapacity; i++) _book()]);
      await tester.pumpAndSettle();

      final keep = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Keep reading'),
      );
      expect(keep.onPressed, isNull);
      expect(find.textContaining('Your desk holds'), findsOneWidget);
    });
  });

  group('the gong', () {
    late List<Object?> haptics;

    Book reading() => _book(
      status: BookStatus.reading,
      startedAt: DateTime.now().subtract(const Duration(days: 2)),
    );
    Book finished({int? rating}) => _book(
      status: BookStatus.finished,
      finishedAt: DateTime.now(),
      rating: rating,
    );

    setUp(() {
      haptics = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments);
            }
            return null;
          });
      when(() => deps.books.changeStatus('dune', BookStatus.finished))
          .thenAnswer((_) async => finished());
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    Future<void> finishIt(WidgetTester tester) async {
      await tester.tap(find.text('Finished it'));
      for (var frame = 0; frame < 90; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
    }

    testWidgets('rings once, with a heavy haptic, when a book is finished', (
      tester,
    ) async {
      await pumpDetail(tester, initial: reading());

      await finishIt(tester);
      book.add(finished());
      await tester.pumpAndSettle();

      expect(deps.gong.plays, 1);
      expect(haptics, ['HapticFeedbackType.heavyImpact']);
      expect(find.textContaining('Finished'), findsOneWidget);
      expect(find.text('Give up (DNF)'), findsNothing);
      expect(find.byType(ReviewSection), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('stays quiet when rating after finishing', (tester) async {
      when(() => deps.books.rate('dune', 5))
          .thenAnswer((_) async => finished(rating: 5));
      await pumpDetail(tester, initial: reading());
      await finishIt(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(FinishSheet),
          matching: find.byTooltip('5 stars'),
        ),
      );
      await tester.tap(find.byKey(FinishSheet.shelveKey));
      await tester.pumpAndSettle();

      verify(() => deps.books.rate('dune', 5)).called(1);
      expect(deps.gong.plays, 1);
      expect(haptics, hasLength(1));
    });

    testWidgets('after a re-read the finish sheet starts from the old review', (
      tester,
    ) async {
      final again = _book(
        status: BookStatus.reading,
        startedAt: DateTime(2026),
        rating: 4,
        notes: 'Sand',
        pastReads: [BookRead(finishedAt: DateTime(2025))],
      );
      when(() => deps.books.changeStatus('dune', BookStatus.finished))
          .thenAnswer(
            (_) async => _book(
              status: BookStatus.finished,
              startedAt: DateTime(2026),
              finishedAt: DateTime(2026, 2),
              rating: 4,
              notes: 'Sand',
            ),
          );
      await pumpDetail(tester, initial: again);
      await finishIt(tester);

      expect(
        find.descendant(
          of: find.byType(FinishSheet),
          matching: find.text('Sand'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(FinishSheet.shelveKey));
      await tester.pumpAndSettle();
      verifyNever(() => deps.books.rate(any(), any()));
      verifyNever(() => deps.books.saveNotes(any(), any()));
    });

    testWidgets('the finish sheet rises after the gong', (tester) async {
      await pumpDetail(tester, initial: reading());

      await tester.tap(find.text('Finished it'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(FinishSheet), findsNothing);

      for (var frame = 0; frame < 60; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(find.byType(FinishSheet), findsOneWidget);
      expect(find.text('One more done'), findsOneWidget);
    });

    Future<Book? Function()> openOverAPage(WidgetTester tester) async {
      Book? left;
      var closed = false;
      tester.view
        ..physicalSize = _phone * 3
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: deps.providers,
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  left = await Navigator.of(context).push<Book>(
                    MaterialPageRoute(
                      builder: (_) =>
                          BookDetailPage(bookId: 'dune', initial: reading()),
                    ),
                  );
                  closed = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return () => closed ? left : null;
    }

    testWidgets('skipping saves nothing and leaves with the finished book', (
      tester,
    ) async {
      final result = await openOverAPage(tester);
      await finishIt(tester);

      await tester.tap(find.byKey(FinishSheet.skipKey));
      await tester.pumpAndSettle();

      expect(result()?.status, BookStatus.finished);
      expect(find.byType(BookDetailPage), findsNothing);
      verifyNever(() => deps.books.rate(any(), any()));
      verifyNever(() => deps.books.saveNotes(any(), any()));
    });

    testWidgets('shelving saves the stars and the note, then leaves', (
      tester,
    ) async {
      when(() => deps.books.rate('dune', 4))
          .thenAnswer((_) async => finished(rating: 4));
      when(() => deps.books.saveNotes('dune', 'Loved the worms')).thenAnswer(
        (_) async => _book(
          status: BookStatus.finished,
          finishedAt: DateTime.now(),
          rating: 4,
          notes: 'Loved the worms',
        ),
      );
      final result = await openOverAPage(tester);
      await finishIt(tester);

      final sheet = find.byType(FinishSheet);
      await tester.tap(
        find.descendant(of: sheet, matching: find.byTooltip('4 stars')),
      );
      await tester.enterText(
        find.descendant(of: sheet, matching: find.byType(TextField)),
        'Loved the worms',
      );
      await tester.tap(find.byKey(FinishSheet.shelveKey));
      await tester.pumpAndSettle();

      verify(() => deps.books.rate('dune', 4)).called(1);
      verify(() => deps.books.saveNotes('dune', 'Loved the worms')).called(1);
      verifyNever(() => deps.books.saveNotes('dune', ''));
      expect(result()?.status, BookStatus.finished);
    });

    testWidgets('stays quiet when opening a finished book', (tester) async {
      await pumpDetail(tester, initial: finished());
      book.add(finished());
      await tester.pumpAndSettle();

      expect(deps.gong.plays, 0);
      expect(haptics, isEmpty);
    });

    testWidgets('stays quiet when finishing fails', (tester) async {
      when(() => deps.books.changeStatus('dune', BookStatus.finished))
          .thenThrow(Exception('disk full'));
      await pumpDetail(tester, initial: reading());

      await finishIt(tester);

      expect(deps.gong.plays, 0);
      expect(haptics, isEmpty);
      expect(find.text('Finished it'), findsOneWidget);
    });

    testWidgets('keeps the haptic when the sound is off', (tester) async {
      deps.gong.soundOn = false;
      await pumpDetail(tester, initial: reading());

      await finishIt(tester);

      expect(deps.gong.plays, 0);
      expect(haptics, ['HapticFeedbackType.heavyImpact']);
    });

    testWidgets('still rings with reduce motion', (tester) async {
      await pumpDetail(tester, initial: reading(), reduceMotion: true);

      await finishIt(tester);

      expect(deps.gong.plays, 1);
      expect(haptics, ['HapticFeedbackType.heavyImpact']);
      expect(find.byType(ReviewSection), findsOneWidget);
    });
  });
  group('pile', () {
    final work = Pile(
      id: 'work',
      name: 'Work',
      sortOrder: 1,
      createdAt: DateTime.utc(2026),
    );

    testWidgets('shows the pile but offers no move while it is the only one', (
      tester,
    ) async {
      await pumpDetail(tester, initial: _book());

      expect(find.text('PILE'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BookFacts),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsNothing,
      );
      await unmount(tester);
    });

    testWidgets('moves the book to another pile of its kind', (tester) async {
      when(deps.piles.watchPiles)
          .thenAnswer((_) => Stream.value([mainPile, work]));
      when(() => deps.books.moveToPile('dune', 'work'))
          .thenAnswer((_) async => _book());
      await pumpDetail(tester, initial: _book());

      await tester.ensureVisible(find.text('PILE'));
      await tester.tap(find.text('PILE'));
      await tester.pumpAndSettle();
      expect(find.text('Move to pile'), findsOneWidget);
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();

      verify(() => deps.books.moveToPile('dune', 'work')).called(1);
      await unmount(tester);
    });
  });

  group('a wish', () {
    final work = Pile(
      id: 'work',
      name: 'Work',
      sortOrder: 1,
      createdAt: DateTime.utc(2026),
    );
    Book wish() => _book(status: BookStatus.wish, pricePaid: null);
    final bought = _book(purchasedAt: DateTime.now());

    late List<Object?> results;

    Future<void> openFromPile(WidgetTester tester) async {
      results = [];
      tester.view
        ..physicalSize = _phone * 3
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: deps.providers,
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async => results.add(
                  await Navigator.of(context).push<Book>(
                    MaterialPageRoute(
                      builder: (_) =>
                          BookDetailPage(bookId: 'dune', initial: wish()),
                    ),
                  ),
                ),
                child: const Text('pile'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('pile'));
      await tester.pumpAndSettle();
    }

    setUp(() {
      when(deps.piles.watchPiles)
          .thenAnswer((_) => Stream.value([mainPile, work, wishlistPile]));
      when(
        () => deps.books.markBought(
          'dune',
          price: any(named: 'price'),
          purchasedAt: any(named: 'purchasedAt'),
          targetPileId: any(named: 'targetPileId'),
        ),
      ).thenAnswer((_) async => bought);
    });

    testWidgets('offers Bought it and counts the days it has been wanted', (
      tester,
    ) async {
      await pumpDetail(tester, initial: wish());

      expect(find.text('Bought it'), findsOneWidget);
      expect(find.text('Start reading'), findsNothing);
      expect(find.text('days you’ve wanted it'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Bought it asks for price, date and pile, then goes back to '
        'the pile with the bought book', (tester) async {
      await openFromPile(tester);

      await tester.ensureVisible(find.text('Bought it'));
      await tester.tap(find.text('Bought it'));
      await tester.pumpAndSettle();
      expect(find.text('You got it'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BoughtSheet),
          matching: find.text('Main'),
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(PurchaseFields.priceKey), '420');
      await tester.tap(find.byKey(PurchaseFields.pileKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Work').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(BoughtSheet.confirmKey));
      await tester.pumpAndSettle();

      verify(
        () => deps.books.markBought(
          'dune',
          price: 420,
          purchasedAt: DateUtils.dateOnly(DateTime.now()),
          targetPileId: 'work',
        ),
      ).called(1);
      expect(find.byType(BookDetailPage), findsNothing);
      expect(results.single, same(bought));
    });

    testWidgets('closing the sheet keeps it a wish', (tester) async {
      await openFromPile(tester);

      await tester.ensureVisible(find.text('Bought it'));
      await tester.tap(find.text('Bought it'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 40));
      await tester.pumpAndSettle();

      verifyNever(
        () => deps.books.markBought(
          any(),
          price: any(named: 'price'),
          purchasedAt: any(named: 'purchasedAt'),
          targetPileId: any(named: 'targetPileId'),
        ),
      );
      expect(find.byType(BookDetailPage), findsOneWidget);
      expect(find.text('Bought it'), findsOneWidget);
    });

    testWidgets('stays when the purchase cannot be saved, and says so', (
      tester,
    ) async {
      when(
        () => deps.books.markBought(
          'dune',
          price: any(named: 'price'),
          purchasedAt: any(named: 'purchasedAt'),
          targetPileId: any(named: 'targetPileId'),
        ),
      ).thenThrow(const PileNotFound('main'));
      await openFromPile(tester);

      await tester.ensureVisible(find.text('Bought it'));
      await tester.tap(find.text('Bought it'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(BoughtSheet.confirmKey));
      await tester.pumpAndSettle();

      expect(find.byType(BookDetailPage), findsOneWidget);
      expect(find.text("Couldn't save that. Try again."), findsOneWidget);
      expect(results, isEmpty);
    });
  });

  group('buy online', () {
    Book thaiWish() => _book(
      status: BookStatus.wish,
      title: 'สี่แผ่นดิน',
      authors: ['คึกฤทธิ์ ปราโมช'],
      pricePaid: null,
    );

    Future<void> tapStore(WidgetTester tester, String name) async {
      final row = find.widgetWithText(ListTile, name);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    testWidgets('a wish lists the stores of its region first', (tester) async {
      deps.stores.region = StoreRegion.global;
      await pumpDetail(tester, initial: thaiWish());

      expect(find.text('BUY ONLINE'), findsOneWidget);
      final names = tester
          .widgetList<ListTile>(find.byType(ListTile))
          .map((tile) => (tile.title! as Text).data)
          .toList();
      expect(names, [
        'Amazon',
        'Bookshop.org',
        'Naiin',
        'SE-ED',
        'Kinokuniya Thailand',
        'Shopee',
      ]);
      expect(find.byIcon(Icons.more_horiz), findsNothing);
      await unmount(tester);
    });

    testWidgets('a store opens its search for the Thai title', (tester) async {
      await pumpDetail(tester, initial: thaiWish());

      await tapStore(tester, 'Naiin');

      expect(deps.stores.opened.single.queryParameters, {
        'title': 'สี่แผ่นดิน คึกฤทธิ์ ปราโมช',
      });
      expect(deps.stores.opened.single.host, 'www.naiin.com');
      await unmount(tester);
    });

    testWidgets('says so when the store cannot be opened', (tester) async {
      deps.stores.opens = false;
      await pumpDetail(tester, initial: thaiWish());

      await tapStore(tester, 'Amazon');

      expect(find.text("Couldn't open Amazon."), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a book you own buys again from the overflow menu', (
      tester,
    ) async {
      await pumpDetail(tester, initial: _book());

      expect(find.text('BUY ONLINE'), findsNothing);
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buy again / as a gift'));
      await tester.pumpAndSettle();
      await tapStore(tester, 'Bookshop.org');

      expect(
        deps.stores.opened.single.toString(),
        'https://bookshop.org/search?keywords=Dune%20Frank%20Herbert',
      );
      expect(find.text('Buy again / as a gift'), findsNothing);
      await unmount(tester);
    });

    testWidgets('closing the sheet opens nothing', (tester) async {
      await pumpDetail(tester, initial: _book(status: BookStatus.finished));

      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buy again / as a gift'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Naiin'), findsNothing);
      expect(deps.stores.opened, isEmpty);
      await unmount(tester);
    });

    const disclosure =
        'We may earn a commission when you buy through these links.';
    const amazonDisclosure =
        'As an Amazon Associate I earn from qualifying purchases.';

    testWidgets('says that links may earn a commission', (tester) async {
      await pumpDetail(tester, initial: thaiWish());

      expect(find.text(disclosure), findsOneWidget);
      expect(find.text(amazonDisclosure), findsNothing);
      await unmount(tester);
    });

    testWidgets("adds Amazon's sentence when its link has a tag", (
      tester,
    ) async {
      deps.stores.stores = const [
        BookStore(
          id: 'amazon',
          name: 'Amazon',
          region: StoreRegion.global,
          textUrl: 'https://www.amazon.com/s?k={title}&tag=me-20',
        ),
      ];
      await pumpDetail(tester, initial: _book(), locale: const Locale('th'));
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ซื้ออีกเล่ม / ซื้อเป็นของขวัญ'));
      await tester.pumpAndSettle();

      expect(
        find.text('เราอาจได้รับค่าคอมมิชชันเมื่อคุณซื้อผ่านลิงก์เหล่านี้'),
        findsOneWidget,
      );
      expect(find.text(amazonDisclosure), findsOneWidget);
      await unmount(tester);
    });

    testWidgets("Amazon's link and its sentence arrive together", (
      tester,
    ) async {
      await pumpDetail(tester, initial: thaiWish());
      expect(find.text(amazonDisclosure), findsNothing);

      deps.stores.stores = const [
        BookStore(
          id: 'amazon',
          name: 'Amazon',
          region: StoreRegion.global,
          textUrl: 'https://www.amazon.com/s?k={title}&tag=me-20',
        ),
      ];
      book.add(_book(status: BookStatus.wish, title: 'ข้างหลังภาพ'));
      await tester.pumpAndSettle();

      expect(find.text('Naiin'), findsNothing);
      expect(find.text(amazonDisclosure), findsOneWidget);
      await tapStore(tester, 'Amazon');
      expect(deps.stores.opened.single.queryParameters['tag'], 'me-20');
      await unmount(tester);
    });

    testWidgets('offers nothing when every store is turned off', (
      tester,
    ) async {
      deps.stores.stores = const [];
      await pumpDetail(tester, initial: thaiWish());
      expect(find.text('BUY ONLINE'), findsNothing);
      expect(find.text(disclosure), findsNothing);
      await unmount(tester);

      await pumpDetail(tester, initial: _book());
      expect(find.byIcon(Icons.more_horiz), findsNothing);
      await unmount(tester);
    });

    testWidgets('speaks Thai', (tester) async {
      deps.stores.region = StoreRegion.thailand;
      await pumpDetail(tester, initial: thaiWish(), locale: const Locale('th'));

      expect(find.text('ซื้อออนไลน์'.toUpperCase()), findsOneWidget);
      expect(find.text('ไทย'), findsNWidgets(4));
      expect(find.text('ต่างประเทศ'), findsNWidgets(2));
      await unmount(tester);
    });
  });

  group('size and spine', () {
    Future<void> show(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    setUp(() {
      when(() => deps.books.setSizeClass(any(), any()))
          .thenAnswer((_) async => _book());
      when(() => deps.books.setSpinePhoto(any(), any()))
          .thenAnswer((_) async => _book());
    });

    testWidgets('shows the measured size and where it comes from', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        initial: _book(
          dimensions: const BookDimensions(heightMm: 250, thicknessMm: 54),
        ),
      );
      await show(tester, find.byKey(SizeChips.chipKey(SizeClass.a5)));

      expect(find.text('25 cm tall · 5.4 cm thick'), findsOneWidget);
      expect(find.text('From Google Books'), findsOneWidget);
      expect(find.text('Photograph the spine'), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing);
    });

    testWidgets('a chip sets the size, and tapping it again clears it', (
      tester,
    ) async {
      final pocket = find.byKey(SizeChips.chipKey(SizeClass.pocket));
      when(() => deps.books.setSizeClass(any(), any()))
          .thenAnswer((_) async => _book(sizeClass: SizeClass.pocket));
      await pumpDetail(tester, initial: _book());
      await show(tester, pocket);
      expect(find.text('Estimated'), findsOneWidget);

      await tester.tap(pocket);
      await tester.pumpAndSettle();
      expect(find.text('Picked by you'), findsOneWidget);
      await tester.tap(pocket);
      await tester.pumpAndSettle();

      verifyInOrder([
        () => deps.books.setSizeClass('dune', SizeClass.pocket),
        () => deps.books.setSizeClass('dune', null),
      ]);
    });

    testWidgets('the photo can be retaken or removed', (tester) async {
      await pumpDetail(tester, initial: _book(spinePhoto: 'spine.png'));
      await show(tester, find.text('Remove photo'));

      expect(find.text('Retake'), findsOneWidget);
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();

      verify(() => deps.books.setSpinePhoto('dune', null)).called(1);
    });
  });
}
