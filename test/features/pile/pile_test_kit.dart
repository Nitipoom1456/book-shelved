import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/widgets/pile_header.dart';
import 'package:book_shelved/features/reading_goal/reading_goal_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const phone = Size(393, 852);

Book pileBook(
  String id, {
  BookStatus status = BookStatus.dong,
  DateTime? addedAt,
  int? spineColor,
}) => Book(
  id: id,
  title: 'Book $id',
  authors: const ['Someone'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: addedAt ?? DateTime.utc(2026, 12, 10),
  pageCount: 300,
  spineColor: spineColor,
);

List<Book> pileBooks(int count) => [
  for (var i = 0; i < count; i++) pileBook('b$i'),
];

Finder spineOf(String id) => find.byWidgetPredicate(
  (widget) => widget is BookSpine && widget.book.id == id,
);

bool isOnTop(WidgetTester tester, String id) {
  final spine = tester.renderObject(spineOf(id));
  return tester
      .hitTestOnBinding(tester.getCenter(spineOf(id)))
      .path
      .any((entry) => entry.target == spine);
}

String onTop(WidgetTester tester, Iterable<Book> books) =>
    books.map((book) => book.id).firstWhere((id) => isOnTop(tester, id));

PileCubit pileCubitOf(WidgetTester tester) => tester
    .element(
      find.byWidgetPredicate(
        (widget) => widget is PileCounter && widget.kind != null,
      ),
    )
    .read<PileCubit>();

class PileLibrary {
  new(this.deps, {required List<Book> pile, List<ScatterPosition>? scatter})
    : _pile = [...pile],
      _scatter = [...?scatter] {
    when(() => deps.books.watchPile(any())).thenAnswer((_) => _pileOut.stream);
    when(deps.books.watchDesk).thenAnswer((_) => _deskOut.stream);
    when(() => deps.piles.watchScatter(any()))
        .thenAnswer((_) => _scatterOut.stream);
    when(() => deps.piles.saveScatter(any(), any())).thenAnswer((call) async {
      saves++;
      _scatter
        ..clear()
        ..addAll(call.positionalArguments[1] as List<ScatterPosition>);
      emitScatter();
    });
    when(() => deps.piles.clearScatter(any())).thenAnswer((_) async {
      _scatter.clear();
      emitScatter();
    });
    when(() => deps.piles.resetOrder(any())).thenAnswer((_) async {
      _pile.sort(Book.byDongAgeNewestFirst);
      _scatter.clear();
      emit();
      emitScatter();
    });
    when(() => deps.piles.reorder(any(), any())).thenAnswer((call) async {
      final order = call.positionalArguments[1] as List<String>;
      orders.add(order);
      final byId = {for (final book in _pile) book.id: book};
      _pile
        ..clear()
        ..addAll([for (final id in order) byId[id]!]);
      emit();
    });
    when(() => deps.books.changeStatus(any(), any())).thenAnswer((call) async {
      final [id as String, status as BookStatus] = call.positionalArguments;
      final moved = pileBook(id, status: status);
      _pile.removeWhere((book) => book.id == id);
      _scatter.removeWhere((position) => position.bookId == id);
      if (status == BookStatus.reading) _desk.add(moved);
      emit();
      emitScatter();
      return moved;
    });
  }

  final AppDependencies deps;
  final List<Book> _pile;
  final List<ScatterPosition> _scatter;
  final _desk = <Book>[];
  int saves = 0;
  final orders = <List<String>>[];
  final _pileOut = StreamController<List<Book>>.broadcast();
  final _deskOut = StreamController<List<Book>>.broadcast();
  final _scatterOut = StreamController<List<ScatterPosition>>.broadcast();

  List<ScatterPosition> get scatter => List.of(_scatter);

  List<String> get order => [for (final book in _pile) book.id];

  void add(Book book) {
    _pile.insert(0, book);
    emit();
  }

  void emit() {
    _pileOut.add(List.of(_pile));
    _deskOut.add(List.of(_desk));
  }

  void emitScatter() => _scatterOut.add(List.of(_scatter));

  Future<void> close() async {
    await _pileOut.close();
    await _deskOut.close();
    await _scatterOut.close();
  }
}

Future<PileLibrary> pumpPilePage(
  WidgetTester tester,
  AppDependencies deps, {
  required List<Book> pile,
  List<ScatterPosition>? scatter,
  bool disableAnimations = false,
  PileLibrary? library,
  List<Object?>? haptics,
  Size size = phone,
  ThemeData? theme,
  GlassQuality glass = GlassQuality.blur,
  EdgeInsets systemGestureInsets = EdgeInsets.zero,
  TextScaler textScaler = TextScaler.noScaling,
  Locale? locale,
}) async {
  final shelf = library ?? PileLibrary(deps, pile: pile, scatter: scatter);
  if (library == null) addTearDown(shelf.close);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics?.add(call.arguments);
      return null;
    },
  );
  tester.view
    ..physicalSize = size * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const PilePage(),
        routes: [
          GoRoute(
            path: 'book/:id',
            builder: (context, state) =>
                Text('detail ${state.pathParameters['id']}'),
          ),
          GoRoute(
            path: 'paywall',
            builder: (context, state) => const PaywallPage(),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: deps.providers,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: disableAnimations,
          systemGestureInsets: systemGestureInsets,
          textScaler: textScaler,
        ),
        child: GlassQualityScope(
          quality: glass,
          child: BlocProvider(
            create: (context) => ReadingGoalCubit(
              books: context.read(),
              goals: context.read(),
              entitlements: context.read(),
            ),
            child: MaterialApp.router(
              key: UniqueKey(),
              routerConfig: router,
              theme: theme ?? AppTheme.light(),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  shelf
    ..emit()
    ..emitScatter();
  await tester.pumpAndSettle();
  return shelf;
}
