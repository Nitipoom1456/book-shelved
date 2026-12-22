import 'dart:async';
import 'dart:math' as math;

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBookRepository extends Mock implements BookRepository;

class _MockSpineColorService extends Mock implements SpineColorService;

class _MockPileRepository extends Mock implements PileRepository;

final _now = DateTime.utc(2026, 12, 10, 12);

Book _book(
  String id, {
  BookStatus status = BookStatus.dong,
  int? pageCount = 300,
  String? coverUrl,
  String? coverPath,
  int? spineColor,
  DateTime? addedAt,
}) => Book(
  id: id,
  title: 'Book $id',
  authors: const ['Someone'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: addedAt ?? DateTime.utc(2026, 12, 10),
  pageCount: pageCount,
  coverUrl: coverUrl,
  coverPath: coverPath,
  spineColor: spineColor,
);

void main() {
  late _MockBookRepository books;
  late _MockSpineColorService spineColors;
  late _MockPileRepository piles;
  late StreamController<List<ScatterPosition>> scatter;
  late StreamController<List<Book>> pile;

  setUpAll(() {
    registerFallbackValue(_book('fallback'));
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() {
    books = _MockBookRepository();
    spineColors = _MockSpineColorService();
    piles = _MockPileRepository();
    scatter = StreamController<List<ScatterPosition>>();
    when(() => piles.watchScatter(any())).thenAnswer((_) => scatter.stream);
    when(() => piles.saveScatter(any(), any())).thenAnswer((_) async {});
    when(() => piles.resetOrder(any())).thenAnswer((_) async {});
    when(() => piles.reorder(any(), any())).thenAnswer((_) async {});
    when(() => piles.clearScatter(any())).thenAnswer((_) async {});
    pile = StreamController<List<Book>>();
    when(() => books.watchPile(any())).thenAnswer((_) => pile.stream);
    when(() => spineColors.ensureSpineColor(any()))
        .thenAnswer((call) async => call.positionalArguments.single as Book);
  });

  tearDown(() async {
    await pile.close();
    await scatter.close();
  });

  PileCubit build({
    String pileId = Pile.defaultId,
    math.Random? random,
    LocalEntitlementService? entitlements,
    PileKind kind = PileKind.dong,
  }) => PileCubit(
    books: books,
    piles: piles,
    spineColors: spineColors,
    entitlements: entitlements ?? LocalEntitlementService(),
    pileId: pileId,
    kind: kind,
    now: () => _now,
    random: random,
  );

  test('starts loading with an empty pile', () {
    expect(build().state, const PileState());
  });

  blocTest<PileCubit, PileState>(
    'watches the pile it was given',
    build: () => build(pileId: 'travel'),
    verify: (_) {
      verify(() => books.watchPile('travel')).called(1);
      verify(() => piles.watchScatter('travel')).called(1);
    },
  );

  blocTest<PileCubit, PileState>(
    'is ready with the pile in repository order once the pile arrives',
    build: build,
    act: (_) => pile.add([_book('newest'), _book('oldest')]),
    expect: () => [
      PileState(
        status: PileStatus.ready,
        asOf: _now,
        pile: [_book('newest'), _book('oldest')],
      ),
    ],
  );

  blocTest<PileCubit, PileState>(
    'fails when the pile stream errors',
    build: build,
    act: (_) => pile.addError(StateError('db closed')),
    expect: () => [const PileState(status: PileStatus.failure)],
  );

  test('stops listening when closed', () async {
    final cubit = build();
    await cubit.close();

    expect(pile.hasListener, isFalse);
  });

  group('spineShown', () {
    blocTest<PileCubit, PileState>(
      'asks for the spine color of a shown book with a cover',
      build: build,
      act: (cubit) => cubit.spineShown(_book('a', coverUrl: 'https://c/a')),
      verify: (_) => verify(
        () => spineColors.ensureSpineColor(_book('a', coverUrl: 'https://c/a')),
      ).called(1),
    );

    blocTest<PileCubit, PileState>(
      'asks for a book with a cover photo',
      build: build,
      act: (cubit) => cubit.spineShown(_book('a', coverPath: '/covers/a.jpg')),
      verify: (_) =>
          verify(() => spineColors.ensureSpineColor(any())).called(1),
    );

    blocTest<PileCubit, PileState>(
      'asks only once per book, even when it scrolls back into view',
      build: build,
      act: (cubit) {
        final book = _book('a', coverUrl: 'https://c/a');
        cubit
          ..spineShown(book)
          ..spineShown(book);
      },
      verify: (_) =>
          verify(() => spineColors.ensureSpineColor(any())).called(1),
    );

    blocTest<PileCubit, PileState>(
      'skips books that already have a color or have no cover',
      build: build,
      act: (cubit) => cubit
        ..spineShown(_book('a', coverUrl: 'https://c/a', spineColor: 1))
        ..spineShown(_book('b')),
      verify: (_) => verifyNever(() => spineColors.ensureSpineColor(any())),
    );

    blocTest<PileCubit, PileState>(
      'does not surface a failed color extraction',
      setUp: () =>
          when(() => spineColors.ensureSpineColor(any()))
              .thenAnswer((_) async => throw Exception('offline')),
      build: build,
      act: (cubit) => cubit.spineShown(_book('a', coverUrl: 'https://c/a')),
      expect: () => <PileState>[],
      errors: () => <Object>[],
    );
  });

  group('age', () {
    Book bought(String id, DateTime purchasedAt) => Book(
      id: id,
      title: id,
      authors: const [],
      status: BookStatus.dong,
      pileId: Pile.defaultId,
      addedAt: _now,
      purchasedAt: purchasedAt,
    );

    test('a spine is clean until the pile has loaded', () async {
      final cubit = build();

      expect(cubit.state.ageOf(bought('a', DateTime.utc(2020))), 0);
      await cubit.close();
    });

    blocTest<PileCubit, PileState>(
      'measures each book against the clock it was given',
      build: build,
      act: (_) => pile.add([
        bought('fresh', _now.subtract(const Duration(days: 10))),
        bought('old', DateTime.utc(2023)),
      ]),
      verify: (cubit) {
        final [fresh, old] = cubit.state.pile;
        expect(cubit.state.ageOf(fresh), 0);
        expect(cubit.state.ageOf(old), 1);
      },
    );

    blocTest<PileCubit, PileState>(
      'counts the days each book has waited, 0 before the pile loads',
      build: build,
      act: (_) =>
          pile.add([bought('fresh', _now.subtract(const Duration(days: 10)))]),
      verify: (cubit) {
        final [fresh] = cubit.state.pile;
        expect(cubit.state.daysOf(fresh), 10);
        expect(const PileState().daysOf(fresh), 0);
      },
    );
  });

  group('over the cap', () {
    List<Book> arrivals(int count) => [
      for (var i = count - 1; i >= 0; i--)
        _book('b$i', addedAt: DateTime.utc(2026, 12).add(Duration(hours: i))),
    ];

    Future<void> load(List<Book> books) async {
      pile.add(books);
      scatter.add(const []);
      await pumpEventQueue();
    }

    blocTest<PileCubit, PileState>(
      'a free pile keeps the first 50 books by arrival and puts the rest on '
      'the floor',
      build: build,
      act: (_) => load(arrivals(52)),
      verify: (cubit) {
        expect(cubit.state.overflow, {'b50', 'b51'});
        expect(cubit.state.stack, hasLength(50));
        expect(
          [for (final book in cubit.state.spilled) book.id],
          ['b50', 'b51'],
        );
        expect(cubit.state.pile, hasLength(52));
      },
    );

    blocTest<PileCubit, PileState>(
      'a free wish pile holds 30',
      build: () => build(kind: PileKind.wish),
      act: (_) => load(arrivals(31)),
      verify: (cubit) => expect(cubit.state.overflow, {'b30'}),
    );

    blocTest<PileCubit, PileState>(
      'lifetime has no cap',
      build: () => build(
        entitlements: LocalEntitlementService(initial: Entitlement.lifetime),
      ),
      act: (_) => load(arrivals(60)),
      verify: (cubit) => expect(cubit.state.overflow, isEmpty),
    );

    final entitlements = LocalEntitlementService();

    blocTest<PileCubit, PileState>(
      'turning to lifetime brings the floor books back as a new arrangement',
      build: () => build(entitlements: entitlements),
      act: (cubit) async {
        await load(arrivals(52));
        entitlements.setForDevelopment(Entitlement.lifetime);
        expect(cubit.limitChanged, isTrue);
        cubit.entitlementChanged();
      },
      tearDown: () => entitlements.setForDevelopment(Entitlement.free),
      verify: (cubit) {
        expect(cubit.state.overflow, isEmpty);
        expect(cubit.state.stack, hasLength(52));
        expect(cubit.state.arrangement, 1);
        expect(cubit.limitChanged, isFalse);
      },
    );

    blocTest<PileCubit, PileState>(
      'a limit change that moves no book keeps the arrangement',
      build: () => build(entitlements: entitlements),
      act: (cubit) async {
        await load(arrivals(10));
        entitlements.setForDevelopment(Entitlement.lifetime);
        cubit.entitlementChanged();
      },
      tearDown: () => entitlements.setForDevelopment(Entitlement.free),
      verify: (cubit) => expect(cubit.state.arrangement, 0),
    );

    blocTest<PileCubit, PileState>(
      'the new book over the cap stays on the pile until it has landed',
      build: build,
      act: (cubit) async {
        await load(arrivals(51));
        expect(cubit.state.overflow, {'b50'});
        cubit.justAdded('b50');
        expect(cubit.state.overflow, isEmpty);
        expect(cubit.state.stack.first.id, 'b50');
        expect(cubit.spillsOnLanding, isTrue);
        cubit.landed('b50');
      },
      verify: (cubit) {
        expect(cubit.state.overflow, {'b50'});
        expect(cubit.spillsOnLanding, isFalse);
      },
    );

    blocTest<PileCubit, PileState>(
      'a new book under the cap does not spill when it lands',
      build: build,
      act: (cubit) async {
        await load(arrivals(5));
        cubit.justAdded('b4');
      },
      verify: (cubit) => expect(cubit.spillsOnLanding, isFalse),
    );

    blocTest<PileCubit, PileState>(
      'when a stacked book leaves, the first floor book climbs back',
      build: build,
      act: (_) async {
        final books = arrivals(52);
        await load(books);
        pile.add([
          for (final book in books)
            if (book.id != 'b3') book,
        ]);
        await pumpEventQueue();
      },
      verify: (cubit) => expect(cubit.state.overflow, {'b51'}),
    );

    blocTest<PileCubit, PileState>(
      'the card stays closed until the floor empties',
      build: build,
      act: (cubit) async {
        final books = arrivals(51);
        await load(books);
        cubit.closeOverflowCard();
        expect(cubit.state.overflowCardClosed, isTrue);
        pile.add(books.skip(1).toList());
        await pumpEventQueue();
        expect(cubit.state.overflow, isEmpty);
        expect(cubit.state.overflowCardClosed, isFalse);
        pile.add(books);
        await pumpEventQueue();
      },
      verify: (cubit) {
        expect(cubit.state.overflow, {'b50'});
        expect(cubit.state.overflowCardClosed, isFalse);
      },
    );

    blocTest<PileCubit, PileState>(
      'a book on the floor over the cap is not gathered while re-arranging',
      build: build,
      act: (cubit) async {
        await load(arrivals(51));
        cubit
          ..startRearranging()
          ..gather('b50');
      },
      verify: (cubit) {
        expect(cubit.state.overflow, {'b50'});
        expect(cubit.state.stack, hasLength(50));
      },
    );
  });

  group('landing', () {
    blocTest<PileCubit, PileState>(
      'justAdded marks the book that should drop onto the pile',
      build: build,
      act: (cubit) => cubit.justAdded('new'),
      expect: () => [const PileState(landing: 'new')],
    );

    blocTest<PileCubit, PileState>(
      'landingStarted clears it so the drop plays once',
      build: build,
      act: (cubit) => cubit
        ..justAdded('new')
        ..landingStarted(),
      expect: () => [const PileState(landing: 'new'), const PileState()],
    );

    blocTest<PileCubit, PileState>(
      'a bought wish lands marked bought until the drop starts',
      build: build,
      act: (cubit) => cubit
        ..justAdded('new', bought: true)
        ..landingStarted(),
      expect: () => [
        const PileState(landing: 'new', landingBought: true),
        const PileState(),
      ],
    );

    blocTest<PileCubit, PileState>(
      'landingStarted does nothing when no book is landing',
      build: build,
      act: (cubit) => cubit.landingStarted(),
      expect: () => <PileState>[],
    );

    blocTest<PileCubit, PileState>(
      'keeps the landing book while the pile updates',
      build: build,
      act: (cubit) {
        cubit.justAdded('new');
        pile.add([_book('new')]);
      },
      expect: () => [
        const PileState(landing: 'new'),
        PileState(
          status: PileStatus.ready,
          asOf: _now,
          pile: [_book('new')],
          landing: 'new',
        ),
      ],
    );
  });

  group('smash', () {
    const start = {'a': (center: Offset(196, 500), angle: 0.01)};
    const position = ScatterPosition(bookId: 'a', x: 0.4, y: 0.8, angle: 1.2);

    Future<void> ready(PileCubit cubit, List<Book> books) async {
      pile.add(books);
      await Future<void>.delayed(Duration.zero);
    }

    blocTest<PileCubit, PileState>(
      'asks the pile for where its books are',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        cubit.smash();
      },
      skip: 1,
      expect: () => [
        PileState(
          status: PileStatus.ready,
          asOf: _now,
          pile: [_book('a')],
          smashRequested: true,
        ),
      ],
    );

    blocTest<PileCubit, PileState>(
      'does nothing before the pile is ready',
      build: build,
      act: (cubit) => cubit.smash(),
      expect: () => <PileState>[],
    );

    blocTest<PileCubit, PileState>(
      'does nothing for an empty pile',
      build: build,
      act: (cubit) async {
        await ready(cubit, []);
        cubit.smash();
      },
      skip: 1,
      expect: () => <PileState>[],
    );

    blocTest<PileCubit, PileState>(
      'does nothing twice in a row',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        cubit
          ..smash()
          ..smash();
      },
      skip: 2,
      expect: () => <PileState>[],
    );

    blocTest<PileCubit, PileState>(
      'does nothing when the pile is already scattered',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        scatter.add([position]);
        await Future<void>.delayed(Duration.zero);
        cubit.smash();
      },
      skip: 2,
      expect: () => <PileState>[],
    );

    blocTest<PileCubit, PileState>(
      'starts the fall from where the books were',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        cubit
          ..smash()
          ..smashFrom(start);
      },
      skip: 2,
      expect: () => [
        PileState(
          status: PileStatus.ready,
          asOf: _now,
          pile: [_book('a')],
          smashFrom: start,
        ),
      ],
      verify: (cubit) => expect(cubit.state.scattered, isTrue),
    );

    blocTest<PileCubit, PileState>(
      'saves where the books came to rest, for books still in the pile',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        await cubit.scattered([
          position,
          const ScatterPosition(bookId: 'gone', x: 0, y: 0, angle: 0),
        ]);
      },
      verify: (_) =>
          verify(() => piles.saveScatter(Pile.defaultId, [position])).called(1),
    );

    blocTest<PileCubit, PileState>(
      'keeps going when the save fails',
      setUp: () =>
          when(() => piles.saveScatter(any(), any()))
              .thenAnswer((_) async => throw const PileNotFound('main')),
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        await cubit.scattered([position]);
      },
      errors: () => <Object>[],
    );

    blocTest<PileCubit, PileState>(
      'a book that a sync takes away in mid-fall is left out of the save',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a'), _book('b')]);
        cubit
          ..smash()
          ..smashFrom(start);
        pile.add([_book('a')]);
        await pumpEventQueue();
        await cubit.scattered([
          position,
          const ScatterPosition(bookId: 'b', x: 0, y: 0, angle: 0),
        ]);
      },
      verify: (_) =>
          verify(() => piles.saveScatter(Pile.defaultId, [position])).called(1),
    );

    blocTest<PileCubit, PileState>(
      'the saved scatter replaces the fall once it arrives',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        cubit
          ..smash()
          ..smashFrom(start);
        scatter.add([position]);
      },
      skip: 3,
      expect: () => [
        PileState(
          status: PileStatus.ready,
          asOf: _now,
          pile: [_book('a')],
          scatter: const {'a': position},
        ),
      ],
      verify: (cubit) => expect(cubit.state.scattered, isTrue),
    );

    blocTest<PileCubit, PileState>(
      'an empty scatter does not cut a fall short',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        cubit
          ..smash()
          ..smashFrom(start);
        scatter.add([]);
      },
      skip: 3,
      expect: () => <PileState>[],
      verify: (cubit) => expect(cubit.state.smashFrom, start),
    );

    blocTest<PileCubit, PileState>(
      'nothing arranges the pile while it falls',
      build: build,
      act: (cubit) async {
        await ready(cubit, [_book('a')]);
        cubit
          ..smash()
          ..smashFrom(start)
          ..startRearranging();
        await cubit.defaultOrder();
        await cubit.shuffle();
      },
      verify: (cubit) {
        expect(cubit.state.rearranging, isFalse);
        expect(cubit.state.smashFrom, start);
        verifyNever(() => piles.resetOrder(any()));
        verifyNever(() => piles.reorder(any(), any()));
      },
    );
  });

  group('arrange', () {
    ScatterPosition onFloor(String id) =>
        ScatterPosition(bookId: id, x: 0.4, y: 0.8, angle: 1.2);

    Future<void> ready(
      List<Book> books, {
      List<ScatterPosition> rows = const [],
    }) async {
      scatter.add(rows);
      pile.add(books);
      await Future<void>.delayed(Duration.zero);
    }

    List<String> ids(List<Book> books) => [for (final book in books) book.id];

    final abc = [_book('a'), _book('b'), _book('c')];

    blocTest<PileCubit, PileState>(
      'Default stacks the books by dong age and clears the floor',
      build: build,
      act: (cubit) async {
        await ready([_book('b'), _book('c'), _book('a')], rows: [onFloor('b')]);
        await cubit.defaultOrder();
      },
      verify: (cubit) {
        expect(ids(cubit.state.pile), ['a', 'b', 'c']);
        expect(cubit.state.scatter, isEmpty);
        expect(cubit.state.arrangement, 1);
        verify(() => piles.resetOrder(Pile.defaultId)).called(1);
      },
    );

    blocTest<PileCubit, PileState>(
      'Shuffle stacks the books in a new order and clears the floor',
      build: () => build(random: math.Random(7)),
      act: (cubit) async {
        await ready(abc, rows: [onFloor('b')]);
        await cubit.shuffle();
      },
      verify: (cubit) {
        final order = ids(cubit.state.pile);
        expect(order, isNot(['a', 'b', 'c']));
        expect(order, unorderedEquals(['a', 'b', 'c']));
        expect(cubit.state.scatter, isEmpty);
        expect(cubit.state.arrangement, 1);
        verify(() => piles.reorder(Pile.defaultId, order)).called(1);
        verify(() => piles.clearScatter(Pile.defaultId)).called(1);
      },
    );

    test('Shuffle never leaves the books where they were', () async {
      final cubit = build(random: math.Random(3));
      addTearDown(cubit.close);
      await ready([_book('a'), _book('b')]);
      for (var round = 0; round < 20; round++) {
        final before = ids(cubit.state.pile);
        await cubit.shuffle();
        expect(ids(cubit.state.pile), isNot(before));
      }
    });

    blocTest<PileCubit, PileState>(
      'Re-arrange moves books up and down and saves on Done',
      build: build,
      act: (cubit) async {
        await ready(abc);
        cubit
          ..startRearranging()
          ..moveInStack('a', 2);
        expect(cubit.state.rearranging, isTrue);
        expect(ids(cubit.state.pile), ['b', 'c', 'a']);
        verifyNever(() => piles.reorder(any(), any()));
        await cubit.doneRearranging();
      },
      verify: (cubit) {
        expect(cubit.state.rearranging, isFalse);
        expect(ids(cubit.state.pile), ['b', 'c', 'a']);
        verify(() => piles.reorder(Pile.defaultId, ['b', 'c', 'a'])).called(1);
      },
    );

    blocTest<PileCubit, PileState>(
      'Done without a change saves nothing',
      build: build,
      act: (cubit) async {
        await ready(abc);
        cubit.startRearranging();
        await cubit.doneRearranging();
      },
      verify: (cubit) {
        expect(cubit.state.rearranging, isFalse);
        verifyNever(() => piles.reorder(any(), any()));
        verifyNever(() => piles.saveScatter(any(), any()));
      },
    );

    blocTest<PileCubit, PileState>(
      'the order being re-arranged holds when the pile changes',
      build: build,
      act: (cubit) async {
        await ready(abc);
        cubit
          ..startRearranging()
          ..moveInStack('a', 2);
        pile.add([_book('d'), ...abc]);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) => expect(ids(cubit.state.pile), ['d', 'b', 'c', 'a']),
    );

    blocTest<PileCubit, PileState>(
      'a book picked off the floor goes on top, and Done saves the rest',
      build: build,
      act: (cubit) async {
        await ready(abc, rows: [onFloor('b'), onFloor('c')]);
        cubit
          ..startRearranging()
          ..gather('c');
        expect(ids(cubit.state.stack), ['c', 'a']);
        expect(cubit.state.scatter.keys, ['b']);
        verifyNever(() => piles.saveScatter(any(), any()));
        await cubit.doneRearranging();
      },
      verify: (cubit) {
        expect(ids(cubit.state.stack), ['c', 'a']);
        expect(ids(cubit.state.floor), ['b']);
        verify(() => piles.reorder(Pile.defaultId, ['c', 'a', 'b'])).called(1);
        verify(() => piles.saveScatter(Pile.defaultId, [onFloor('b')]))
            .called(1);
      },
    );

    blocTest<PileCubit, PileState>(
      'a book is picked off the floor only while re-arranging',
      build: build,
      act: (cubit) async {
        await ready(abc, rows: [onFloor('b')]);
        cubit.gather('b');
      },
      verify: (cubit) => expect(cubit.state.scatter.keys, ['b']),
    );

    blocTest<PileCubit, PileState>(
      'Smash waits until every book is back on the pile',
      build: build,
      act: (cubit) async {
        await ready(abc, rows: [onFloor('b')]);
        cubit.smash();
      },
      verify: (cubit) {
        expect(cubit.state.canSmash, isFalse);
        expect(cubit.state.smashRequested, isFalse);
      },
    );

    blocTest<PileCubit, PileState>(
      'a book added to a scattered pile falls in among the books',
      build: build,
      act: (cubit) async {
        await ready([_book('a')], rows: [onFloor('a')]);
        pile.add([_book('n'), _book('a')]);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.fullyScattered, isTrue);
        expect(cubit.state.scatter['n']!.y, lessThan(0));
        scatter.add([onFloor('a'), onFloor('n')]);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) {
        expect(cubit.state.fullyScattered, isTrue);
        expect(cubit.state.scatter['n'], onFloor('n'));
      },
    );

    blocTest<PileCubit, PileState>(
      'a book added to a stacked pile lands on the pile',
      build: build,
      act: (cubit) async {
        await ready([_book('a')]);
        pile.add([_book('n'), _book('a')]);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) {
        expect(ids(cubit.state.stack), ['n', 'a']);
        expect(cubit.state.scatter, isEmpty);
      },
    );
  });
}
