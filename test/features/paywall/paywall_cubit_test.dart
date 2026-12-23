import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:book_shelved/features/paywall/paywall_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late AppDependencies deps;

  setUp(() {
    deps = AppDependencies();
    deps.shop.isOpen = true;
  });

  PaywallCubit build() =>
      PaywallCubit(deps.shop, deps.entitlements, deps.books);

  blocTest<PaywallCubit, PaywallState>(
    'loads the price, then buys',
    build: build,
    act: (cubit) async {
      await pumpEventQueue();
      await cubit.buy();
      await pumpEventQueue();
    },
    verify: (cubit) {
      expect(cubit.state.price, '฿399.00');
      expect(cubit.state.owned, isTrue);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.answer, (
        task: PaywallTask.buy,
        outcome: PurchaseOutcome.owned,
      ));
    },
  );

  blocTest<PaywallCubit, PaywallState>(
    'does one thing at a time',
    setUp: () {
      deps.shop.working = Completer<void>().future;
    },
    build: build,
    act: (cubit) async {
      await pumpEventQueue();
      cubit.buy().ignore();
      await cubit.buy();
      await cubit.restore();
    },
    verify: (_) {
      expect(deps.shop.buys, 1);
      expect(deps.shop.restores, 0);
    },
  );

  test('buys nothing once Lifetime is there, or the page is gone', () async {
    final owned = build();
    await pumpEventQueue();
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();
    await owned.buy();
    await owned.close();

    deps.entitlements.setForDevelopment(Entitlement.free);
    final closed = build();
    await pumpEventQueue();
    await closed.close();
    await closed.buy();

    expect(deps.shop.buys, 0);
  });
}
