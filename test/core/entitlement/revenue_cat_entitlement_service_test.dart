import 'dart:async';

import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:book_shelved/core/entitlement/revenue_cat_entitlement_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/app_dependencies.dart';
import '../../helpers/fake_store_sdk.dart';

const _anna = Account(id: 'anna', providers: {SignInProvider.apple});
const _ben = Account(id: 'ben', providers: {SignInProvider.google});
const _offline = 35;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FakeStoreSdk sdk;
  late FakeAuth auth;
  RevenueCatEntitlementService? running;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    sdk = FakeStoreSdk();
    auth = FakeAuth();
  });

  tearDown(() async {
    await running?.close();
    running = null;
    sdk.remove();
  });

  Future<RevenueCatEntitlementService> launch() async {
    await running?.close();
    final service = await RevenueCatEntitlementService.load(
      auth,
      apiKey: 'key',
    );
    running = service..start();
    return service;
  }

  Future<RevenueCatEntitlementService> settled() async {
    final service = await launch();
    await pumpEventQueue();
    return service;
  }

  Future<void> show(Account? account) async {
    auth.show(account);
    await pumpEventQueue();
  }

  void resume() => [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(binding.handleAppLifecycleStateChanged);

  test(
    'a free user who never opens the paywall never reaches the store',
    () async {
      final service = await settled();
      resume();
      await pumpEventQueue();

      expect(service.current, Entitlement.free);
      expect(sdk.calls, isEmpty);
    },
  );

  test('the store starts with the account that is signed in', () async {
    auth.user = _anna;
    sdk.owners.add('anna');
    final service = await settled();

    expect(sdk.calls, ['setup anna', 'getCustomerInfo']);
    expect(service.current, Entitlement.lifetime);
  });

  test('Lifetime is there at once on the next launch, offline too', () async {
    auth.user = _anna;
    sdk.owners.add('anna');
    await settled();

    sdk.errors.addAll({'getCustomerInfo': _offline});
    final next = await launch();
    expect(next.current, Entitlement.lifetime);
    await pumpEventQueue();
    expect(next.current, Entitlement.lifetime);
  });

  test('a refund takes it away, for the next launch as well', () async {
    auth.user = _anna;
    sdk.owners.add('anna');
    final service = await settled();

    await sdk.update('anna', lifetime: false);
    expect(service.current, Entitlement.free);
    expect((await launch()).current, Entitlement.free);
  });

  test('signing out is free at once, and signing back in is not', () async {
    auth.user = _anna;
    sdk.owners.add('anna');
    final service = await settled();
    final seen = <Entitlement>[];
    final watching = service.watch().listen(seen.add);

    auth.show(null);
    expect(service.current, Entitlement.free);
    await pumpEventQueue();
    expect(sdk.calls.last, 'logOut');

    await show(_anna);
    expect(seen, [
      Entitlement.lifetime,
      Entitlement.free,
      Entitlement.lifetime,
    ]);
    await watching.cancel();
  });

  test('one account does not unlock another', () async {
    auth.user = _anna;
    sdk.owners.add('anna');
    final service = await settled();

    sdk.waits['logIn'] = Completer();
    await show(_ben);
    await sdk.update('anna', lifetime: true);
    expect(service.current, Entitlement.free);

    sdk.waits.remove('logIn')!.complete();
    await pumpEventQueue();
    expect(sdk.user, 'ben');
    expect(service.current, Entitlement.free);
  });

  test('switching twice in a hurry ends on the last account', () async {
    final service = await settled();
    await service.price();
    sdk
      ..owners.add('ben')
      ..waits['logIn'] = Completer();
    await show(_anna);
    final slow = sdk.waits.remove('logIn')!;
    await show(_ben);
    slow.complete();
    await pumpEventQueue();

    expect(sdk.user, 'ben');
    expect(service.current, Entitlement.lifetime);
  });

  test('a login that failed is tried again when the app comes back', () async {
    final service = await settled();
    await service.price();
    sdk
      ..owners.add('anna')
      ..errors['logIn'] = _offline;
    await show(_anna);
    expect(service.current, Entitlement.free);

    sdk.errors.clear();
    resume();
    await pumpEventQueue();
    expect(service.current, Entitlement.lifetime);
  });

  test('the price is the text of the store, signed in or not', () async {
    final service = await settled();
    expect(await service.price(), '฿399.00');
    expect(sdk.calls.first, 'setup null');

    sdk.hasOffer = false;
    expect(await service.price(), isNull);
    sdk.errors['getOfferings'] = _offline;
    expect(await service.price(), isNull);
  });

  test('buying waits for the login, then unlocks', () async {
    final service = await settled();
    await service.price();
    sdk.waits['logIn'] = Completer();
    await show(_anna);
    final buying = service.buy();
    await pumpEventQueue();
    expect(sdk.calls, isNot(contains('purchasePackage')));

    sdk.waits.remove('logIn')!.complete();
    expect(await buying, PurchaseOutcome.owned);
    expect(sdk.owners, {'anna'});
    expect(service.current, Entitlement.lifetime);
  });

  test('never charges when the account has it already', () async {
    auth.user = _anna;
    sdk.errors['getCustomerInfo'] = _offline;
    final service = await settled();
    sdk
      ..errors.clear()
      ..owners.add('anna');

    expect(await service.buy(), PurchaseOutcome.owned);
    expect(sdk.calls, isNot(contains('purchasePackage')));
  });

  test('never charges without knowing whether the account has it', () async {
    auth.user = _anna;
    final service = await settled();
    sdk.errors['getCustomerInfo'] = _offline;

    expect(await service.buy(), PurchaseOutcome.offline);
    expect(sdk.calls, isNot(contains('purchasePackage')));
  });

  test('never charges while signed out', () async {
    final service = await settled();

    expect(await service.buy(), PurchaseOutcome.failed);
    expect(await service.restore(), PurchaseOutcome.failed);
    expect(sdk.calls, isEmpty);
  });

  for (final (code, outcome) in const [
    (1, PurchaseOutcome.cancelled),
    (2, PurchaseOutcome.failed),
    (10, PurchaseOutcome.offline),
    (20, PurchaseOutcome.pending),
    (32, PurchaseOutcome.offline),
    (_offline, PurchaseOutcome.offline),
  ]) {
    test('store error $code is $outcome, and stays free', () async {
      auth.user = _anna;
      final service = await settled();
      sdk.errors['purchasePackage'] = code;

      expect(await service.buy(), outcome);
      expect(service.current, Entitlement.free);
    });
  }

  test('a pending payment unlocks once it goes through', () async {
    auth.user = _anna;
    final service = await settled();
    sdk.errors['purchasePackage'] = 20;
    await service.buy();

    await sdk.update('anna', lifetime: true);
    expect(service.current, Entitlement.lifetime);
  });

  test('buying what the store account owns restores it', () async {
    auth.user = _anna;
    final service = await settled();
    sdk
      ..errors['purchasePackage'] = 6
      ..waits['restorePurchases'] = Completer();
    final buying = service.buy();
    await pumpEventQueue();
    sdk.owners.add('anna');
    sdk.waits.remove('restorePurchases')!.complete();

    expect(await buying, PurchaseOutcome.owned);
  });

  test('a purchase that unlocks nothing is not a success', () async {
    auth.user = _anna;
    sdk.grants = false;
    final service = await settled();

    expect(await service.buy(), PurchaseOutcome.failed);
    sdk.hasOffer = false;
    expect(await service.buy(), PurchaseOutcome.failed);
  });

  test('restoring finds a purchase, or says there is none', () async {
    auth.user = _anna;
    final service = await settled();
    expect(await service.restore(), PurchaseOutcome.nothingToRestore);

    sdk.waits['restorePurchases'] = Completer();
    final restoring = service.restore();
    await pumpEventQueue();
    sdk.owners.add('anna');
    sdk.waits.remove('restorePurchases')!.complete();
    expect(await restoring, PurchaseOutcome.owned);
  });
}
