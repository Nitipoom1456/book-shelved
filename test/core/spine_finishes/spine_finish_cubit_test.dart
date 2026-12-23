import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/spine_finishes/spine_finish_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late AppDependencies deps;
  late SpineFinishCubit cubit;

  Pile pile(String id, [SpineFinish? finish]) => Pile(
    id: id,
    name: id,
    sortOrder: 0,
    createdAt: DateTime.utc(2026),
    spineFinish: finish,
  );

  setUp(() {
    deps = AppDependencies();
    when(deps.piles.watchPiles).thenAnswer(
      (_) => Stream.value([pile('main'), pile('trip', SpineFinish.foil)]),
    );
    when(() => deps.books.setSpineFinish(any(), any()))
        .thenAnswer((_) async => storedBook(const NewBook(title: 'Dune')));
    when(() => deps.piles.setSpineFinish(any(), any()))
        .thenAnswer((_) async {});
  });

  Future<SpineFinishCubit> start({bool lifetime = false}) async {
    if (lifetime) deps.entitlements.setForDevelopment(Entitlement.lifetime);
    cubit = SpineFinishCubit(
      books: deps.books,
      piles: deps.piles,
      entitlements: deps.entitlements,
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  test('knows the finish of every pile that has one', () async {
    await start(lifetime: true);

    expect(
      cubit.state,
      const SpineFinishState(unlocked: true, piles: {'trip': SpineFinish.foil}),
    );
  });

  test('Lifetime saves at once', () async {
    await start(lifetime: true);

    expect(
      await cubit.giveBook('dune', SpineFinish.cloth),
      SpineFinishOutcome.saved,
    );
    expect(await cubit.givePile('main', null), SpineFinishOutcome.saved);

    verify(() => deps.books.setSpineFinish('dune', SpineFinish.cloth));
    verify(() => deps.piles.setSpineFinish('main', null));
  });

  test('a free user saves once Lifetime arrives, and only once', () async {
    await start();
    expect(
      await cubit.giveBook('dune', SpineFinish.cloth),
      SpineFinishOutcome.needsLifetime,
    );
    verifyNever(() => deps.books.setSpineFinish(any(), any()));

    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();
    cubit.forgetWanted();
    deps.entitlements
      ..setForDevelopment(Entitlement.free)
      ..setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();

    expect(cubit.state.unlocked, isTrue);
    verify(() => deps.books.setSpineFinish('dune', SpineFinish.cloth))
        .called(1);
  });

  test('leaving the paywall forgets it', () async {
    await start();
    await cubit.givePile('main', SpineFinish.foil);
    cubit.forgetWanted();

    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();

    verifyNever(() => deps.piles.setSpineFinish(any(), any()));
  });

  test('losing Lifetime locks the finishes and keeps them', () async {
    await start(lifetime: true);

    deps.entitlements.setForDevelopment(Entitlement.free);
    await pumpEventQueue();

    expect(
      cubit.state,
      const SpineFinishState(
        unlocked: false,
        piles: {'trip': SpineFinish.foil},
      ),
    );
  });

  test('a write that fails is reported', () async {
    when(() => deps.books.setSpineFinish(any(), any()))
        .thenThrow(Exception('disk'));
    await start(lifetime: true);

    expect(
      await cubit.giveBook('dune', SpineFinish.cloth),
      SpineFinishOutcome.failed,
    );
  });
}
