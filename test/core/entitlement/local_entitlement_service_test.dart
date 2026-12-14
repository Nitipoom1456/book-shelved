import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalEntitlementService service;

  setUp(() => service = LocalEntitlementService());

  tearDown(() => service.close());

  test('starts free', () {
    expect(service.current, Entitlement.free);
  });

  test('can start with another entitlement', () async {
    final lifetime = LocalEntitlementService(initial: Entitlement.lifetime);

    expect(lifetime.current, Entitlement.lifetime);
    await lifetime.close();
  });

  test('reads no dev entitlement from an empty environment', () async {
    final fromEnvironment = LocalEntitlementService.fromEnvironment();

    expect(fromEnvironment.current, Entitlement.free);
    await fromEnvironment.close();
  });

  test('watch gives a new listener the current entitlement first', () async {
    service.setForDevelopment(Entitlement.lifetime);

    expect(await service.watch().first, Entitlement.lifetime);
  });

  test('watch emits each change', () async {
    final seen = <Entitlement>[];
    final subscription = service.watch().listen(seen.add);
    await pumpEventQueue();

    service
      ..setForDevelopment(Entitlement.lifetime)
      ..setForDevelopment(Entitlement.free);
    await pumpEventQueue();

    expect(seen, [Entitlement.free, Entitlement.lifetime, Entitlement.free]);
    await subscription.cancel();
  });

  test('watch skips a switch to the same entitlement', () async {
    final seen = <Entitlement>[];
    final subscription = service.watch().listen(seen.add);
    await pumpEventQueue();

    service.setForDevelopment(Entitlement.free);
    await pumpEventQueue();

    expect(seen, [Entitlement.free]);
    await subscription.cancel();
  });

  test('every listener gets its own stream', () async {
    final first = <Entitlement>[];
    final second = <Entitlement>[];
    final subscriptions = [
      service.watch().listen(first.add),
      service.watch().listen(second.add),
    ];
    await pumpEventQueue();

    service.setForDevelopment(Entitlement.lifetime);
    await pumpEventQueue();

    expect(first, [Entitlement.free, Entitlement.lifetime]);
    expect(second, [Entitlement.free, Entitlement.lifetime]);
    await Future.wait(subscriptions.map((s) => s.cancel()));
  });

  test('close ends every watch', () async {
    final done = service.watch().toList();

    await service.close();

    expect(await done, [Entitlement.free]);
  });
}
