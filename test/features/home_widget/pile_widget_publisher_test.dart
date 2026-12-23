import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/home_widget/pile_widget_publisher.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late AppDependencies deps;
  late StreamController<List<Book>> unread;
  late StreamController<List<Book>> main;
  late StreamController<List<Pile>> piles;
  late DateTime clock;
  late Locale locale;
  late PileWidgetPublisher publisher;

  List<Book> books(int count) => [
    for (var i = 0; i < count; i++)
      storedBook(NewBook(title: 'Book $i'), id: '$i'),
  ];

  void load(int count) {
    unread.add(books(count));
    main.add(books(count));
    piles.add([mainPile]);
  }

  Future<void> publish() async {
    await pumpEventQueue();
    await publisher.flush();
  }

  PileWidgetPublisher build() => PileWidgetPublisher(
    books: deps.books,
    piles: deps.piles,
    entitlements: deps.entitlements,
    photos: deps.spinePhotos,
    widgets: deps.homeWidgets,
    now: () => clock,
    locale: () => locale,
  );

  setUp(() {
    deps = AppDependencies();
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    unread = StreamController();
    main = StreamController();
    piles = StreamController();
    clock = DateTime(2026, 12, 23, 23, 30);
    locale = const Locale('en');
    when(() => deps.books.watchUnread()).thenAnswer((_) => unread.stream);
    when(() => deps.books.watchPile(Pile.defaultId))
        .thenAnswer((_) => main.stream);
    when(deps.piles.watchPiles).thenAnswer((_) => piles.stream);
  });

  Map<String, Object?> pileOf(Map<String, Object?> card) =>
      card['pile']! as Map<String, Object?>;

  group('while the app runs', () {
    setUp(() => publisher = build()..start());
    tearDown(() => publisher.close());

    test('waits until books and piles are all known', () async {
      unread.add(books(2));
      main.add(books(2));
      await publish();
      expect(deps.homeWidgets.shown, isEmpty);

      piles.add([mainPile]);
      await publish();
      expect(deps.homeWidgets.shown, hasLength(1));
    });

    test('a changed pile sends a new card and a new picture', () async {
      load(3);
      await publish();
      load(2);
      await publish();

      expect(deps.homeWidgets.shown.map((card) => pileOf(card)['books']), [
        '3 books waiting',
        '2 books waiting',
      ]);
      expect(deps.homeWidgets.pictures, everyElement(isNotEmpty));
      expect(
        deps.homeWidgets.pictures.first,
        isNot(deps.homeWidgets.pictures[1]),
      );
    });

    test('nothing changed, nothing sent', () async {
      load(3);
      await publish();
      load(3);
      await publish();

      expect(deps.homeWidgets.shown, hasLength(1));
    });

    test('a new day, language or finish is a change', () async {
      load(3);
      await publish();
      clock = DateTime(2026, 12, 24, 0, 1);
      await publish();
      locale = const Locale('th');
      await publish();
      piles.add([
        Pile(
          id: mainPile.id,
          name: mainPile.name,
          sortOrder: 0,
          createdAt: mainPile.createdAt,
          spineFinish: SpineFinish.cloth,
        ),
      ]);
      await publish();

      expect(deps.homeWidgets.shown, hasLength(4));
      expect(pileOf(deps.homeWidgets.shown.last)['books'], 'ดองอยู่ 3 เล่ม');
    });

    test('a free phone gets the offer, once, with no picture', () async {
      deps.entitlements.setForDevelopment(Entitlement.free);
      load(3);
      await publish();
      load(2);
      await publish();

      expect(deps.homeWidgets.shown.single['unlocked'], isFalse);
      expect(deps.homeWidgets.pictures.single, isNull);
    });

    test('buying Lifetime fills the widget in', () async {
      deps.entitlements.setForDevelopment(Entitlement.free);
      load(3);
      await publish();
      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      await publish();

      expect(deps.homeWidgets.shown.last['unlocked'], isTrue);
      expect(deps.homeWidgets.pictures.last, isNotNull);
    });

    test('an empty pile sends no picture', () async {
      load(0);
      await publish();

      expect(deps.homeWidgets.pictures.single, isNull);
    });

    test('a failed send is tried again', () async {
      deps.homeWidgets.fails = true;
      load(3);
      await publish();
      deps.homeWidgets.fails = false;
      await publish();

      expect(deps.homeWidgets.shown, hasLength(1));
    });

    test('leaving the app sends what is still waiting', () async {
      load(0);
      await pumpEventQueue();
      expect(deps.homeWidgets.shown, isEmpty);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await pumpEventQueue();
      expect(deps.homeWidgets.shown, hasLength(1));

      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  });

  testWidgets('a burst of changes is sent once, a moment later', (
    tester,
  ) async {
    publisher = build()..start();
    load(0);
    await tester.pump();
    unread.add(books(1));
    await tester.pump(PileWidgetPublisher.settle ~/ 2);
    expect(deps.homeWidgets.shown, isEmpty);

    await tester.pump(PileWidgetPublisher.settle);
    expect(deps.homeWidgets.shown, hasLength(1));
    expect(deps.homeWidgets.shown.single, contains('book'));
    unawaited(publisher.close());
  });

  testWidgets('buying Lifetime is enough to send a new card', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.free);
    publisher = build()..start();
    load(0);
    await tester.pump(PileWidgetPublisher.settle);
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await tester.pump();
    await tester.pump(PileWidgetPublisher.settle);

    expect(deps.homeWidgets.shown.map((card) => card['unlocked']), [
      false,
      true,
    ]);
    unawaited(publisher.close());
  });
}
