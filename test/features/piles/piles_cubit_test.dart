import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockPileRepository extends Mock implements PileRepository;

final _created = DateTime.utc(2026, 12, 16);

Pile _pile(String id, int sortOrder, {PileKind kind = PileKind.dong}) => Pile(
  id: id,
  name: id,
  sortOrder: sortOrder,
  createdAt: _created,
  kind: kind,
);

final Pile _main = _pile(Pile.defaultId, 0);
final Pile _wishlist = _pile(Pile.defaultWishId, 1, kind: PileKind.wish);
final Pile _work = _pile('work', 2);
final Book _arrival = Book(
  id: 'new',
  title: 'New',
  authors: const [],
  status: BookStatus.dong,
  pileId: 'work',
  addedAt: _created,
);

void main() {
  late _MockPileRepository repository;
  late StreamController<List<Pile>> piles;
  late StreamController<Map<String, int>> counts;

  setUpAll(() => registerFallbackValue(PileKind.dong));

  setUp(() {
    repository = _MockPileRepository();
    piles = StreamController.broadcast();
    counts = StreamController.broadcast();
    when(repository.watchPiles).thenAnswer((_) => piles.stream);
    when(repository.watchStackCounts).thenAnswer((_) => counts.stream);
  });

  tearDown(() async {
    await piles.close();
    await counts.close();
  });

  PilesCubit build({Entitlement entitlement = Entitlement.lifetime}) =>
      PilesCubit(
        piles: repository,
        entitlements: LocalEntitlementService(initial: entitlement),
      );

  blocTest<PilesCubit, PilesState>(
    'orders dong piles before wish piles, each by sort order',
    build: build,
    act: (_) => piles.add([_wishlist, _work, _main]),
    expect: () => [
      PilesState(status: PilesStatus.ready, piles: [_main, _work, _wishlist]),
    ],
    verify: (cubit) => expect(cubit.state.current, _main),
  );

  blocTest<PilesCubit, PilesState>(
    'keeps the stacked book counts',
    build: build,
    act: (cubit) async {
      piles.add([_main]);
      await pumpEventQueue();
      counts.add({Pile.defaultId: 3});
    },
    skip: 1,
    expect: () => [
      PilesState(
        status: PilesStatus.ready,
        piles: [_main],
        counts: const {Pile.defaultId: 3},
      ),
    ],
    verify: (cubit) {
      expect(cubit.state.countOf(Pile.defaultId), 3);
      expect(cubit.state.countOf('work'), 0);
    },
  );

  blocTest<PilesCubit, PilesState>(
    'selects a pile by id and ignores one it does not know',
    build: build,
    act: (cubit) async {
      piles.add([_main, _work]);
      await pumpEventQueue();
      cubit
        ..select('work')
        ..select('missing');
    },
    skip: 1,
    expect: () => [
      PilesState(
        status: PilesStatus.ready,
        piles: [_main, _work],
        currentId: 'work',
      ),
    ],
    verify: (cubit) => expect(cubit.state.currentIndex, 1),
  );

  blocTest<PilesCubit, PilesState>(
    'shows the shelf as the page after the last pile',
    build: build,
    act: (cubit) async {
      piles.add([_main, _work]);
      await pumpEventQueue();
      cubit.showShelf();
    },
    skip: 1,
    verify: (cubit) {
      expect(cubit.state.shelfShown, isTrue);
      expect(cubit.state.currentIndex, 2);
      expect(cubit.state.current, _main);
    },
  );

  blocTest<PilesCubit, PilesState>(
    'keeps the shelf shown when the piles change',
    build: build,
    act: (cubit) async {
      piles.add([_main]);
      await pumpEventQueue();
      cubit.showShelf();
      piles.add([_main, _work]);
    },
    skip: 2,
    verify: (cubit) => expect(cubit.state.currentIndex, 2),
  );

  blocTest<PilesCubit, PilesState>(
    'selecting a pile leaves the shelf',
    build: build,
    act: (cubit) async {
      piles.add([_main, _work]);
      await pumpEventQueue();
      cubit
        ..showShelf()
        ..select('work');
    },
    skip: 2,
    verify: (cubit) {
      expect(cubit.state.shelfShown, isFalse);
      expect(cubit.state.currentIndex, 1);
    },
  );

  blocTest<PilesCubit, PilesState>(
    'falls back to the default pile of its kind when the current one goes',
    build: build,
    act: (cubit) async {
      piles.add([_main, _work]);
      await pumpEventQueue();
      cubit.select('work');
      piles.add([_main]);
    },
    skip: 2,
    expect: () => [
      PilesState(
        status: PilesStatus.ready,
        piles: [_main],
        currentId: Pile.defaultId,
      ),
    ],
  );

  blocTest<PilesCubit, PilesState>(
    'a created pile becomes the current one',
    setUp: () =>
        when(() => repository.createPile('Work', PileKind.dong))
            .thenAnswer((_) async => _work),
    build: build,
    act: (cubit) async {
      piles.add([_main]);
      await pumpEventQueue();
      expect(await cubit.create('Work', PileKind.dong), _work);
      piles.add([_main, _work]);
    },
    skip: 1,
    expect: () => [
      PilesState(status: PilesStatus.ready, piles: [_main], currentId: 'work'),
      PilesState(
        status: PilesStatus.ready,
        piles: [_main, _work],
        currentId: 'work',
      ),
    ],
  );

  blocTest<PilesCubit, PilesState>(
    'a free user keeps one pile of each kind and creates no more',
    build: () => build(entitlement: Entitlement.free),
    act: (cubit) async {
      piles.add([_main]);
      await pumpEventQueue();
      expect(cubit.canCreate(PileKind.dong), isFalse);
      expect(cubit.canCreate(PileKind.wish), isTrue);
      expect(cubit.canCreateAny, isTrue);
      expect(await cubit.create('Work', PileKind.dong), isNull);
      piles.add([_main, _wishlist]);
      await pumpEventQueue();
      expect(cubit.canCreateAny, isFalse);
    },
    verify: (_) => verifyNever(() => repository.createPile(any(), any())),
  );

  blocTest<PilesCubit, PilesState>(
    'lifetime creates as many piles as you like',
    build: build,
    act: (cubit) async {
      piles.add([_main, _wishlist, _work]);
      await pumpEventQueue();
      expect(cubit.canCreate(PileKind.dong), isTrue);
      expect(cubit.canCreate(PileKind.wish), isTrue);
    },
  );

  blocTest<PilesCubit, PilesState>(
    'reports a failed create without changing the current pile',
    setUp: () =>
        when(() => repository.createPile(any(), any()))
            .thenThrow(ArgumentError('blank')),
    build: build,
    act: (cubit) async => expect(await cubit.create(' ', PileKind.dong), null),
    expect: () => <PilesState>[],
  );

  blocTest<PilesCubit, PilesState>(
    'renames and deletes through the repository',
    setUp: () {
      when(() => repository.renamePile('work', 'Office'))
          .thenAnswer((_) async {});
      when(() => repository.deletePile('work')).thenAnswer((_) async {});
      when(() => repository.deletePile(Pile.defaultId))
          .thenThrow(const FormatException());
    },
    build: build,
    act: (cubit) async {
      expect(await cubit.rename('work', 'Office'), isTrue);
      expect(await cubit.delete('work'), isTrue);
      expect(await cubit.delete(Pile.defaultId), isFalse);
    },
    expect: () => <PilesState>[],
  );

  blocTest<PilesCubit, PilesState>(
    'reorders one kind and keeps the other in place',
    setUp: () =>
        when(() => repository.reorderPiles(any())).thenAnswer((_) async {}),
    build: build,
    act: (cubit) async {
      piles.add([_main, _work, _wishlist]);
      await pumpEventQueue();
      await cubit.reorder(PileKind.dong, ['work', Pile.defaultId]);
    },
    verify: (_) => verify(
      () =>
          repository.reorderPiles(['work', Pile.defaultId, Pile.defaultWishId]),
    ).called(1),
  );

  blocTest<PilesCubit, PilesState>(
    'a book that arrives shows its pile until it has landed',
    build: build,
    act: (cubit) async {
      piles.add([_main, _work]);
      await pumpEventQueue();
      cubit
        ..arrive(_arrival)
        ..landed()
        ..landed();
    },
    skip: 1,
    expect: () => [
      PilesState(
        status: PilesStatus.ready,
        piles: [_main, _work],
        currentId: 'work',
        landing: _arrival,
      ),
      PilesState(
        status: PilesStatus.ready,
        piles: [_main, _work],
        currentId: 'work',
      ),
    ],
  );

  blocTest<PilesCubit, PilesState>(
    'a bought wish arrives marked bought, and landing clears the mark',
    build: build,
    act: (cubit) async {
      piles.add([_main, _work]);
      await pumpEventQueue();
      cubit
        ..arrive(_arrival, bought: true)
        ..landed();
    },
    skip: 1,
    expect: () => [
      PilesState(
        status: PilesStatus.ready,
        piles: [_main, _work],
        currentId: 'work',
        landing: _arrival,
        landingBought: true,
      ),
      PilesState(
        status: PilesStatus.ready,
        piles: [_main, _work],
        currentId: 'work',
      ),
    ],
  );

  blocTest<PilesCubit, PilesState>(
    'reports a broken stream',
    build: build,
    act: (_) => piles.addError(StateError('db')),
    expect: () => [const PilesState(status: PilesStatus.failure)],
  );
}
