import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/sync/api_sync_service.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_sync_server.dart';
import '../../helpers/sync_device.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeSyncServer server;
  late Device phone;

  setUp(() async {
    server = FakeSyncServer()..paid = false;
    phone = Device(server, DateTime.now);
    await phone.books.addBook(const NewBook(title: 'Dune'));
  });

  tearDown(() => phone.close());

  int checks() => server.calls
      .where((call) => call == 'POST ${ApiSyncService.entitlementCheck}')
      .length;

  test('right after a purchase the server checks it, then syncs', () async {
    server.bought = true;

    expect(await phone.run(), SyncStatus.synced);
    expect(checks(), 1);
    expect(server.rows('books').map((row) => row['title']), ['Dune']);

    expect(await phone.run(), SyncStatus.synced);
    expect(checks(), 1);
  });

  test('a server that sees no purchase is asked once a run', () async {
    expect(await phone.run(), SyncStatus.failed);

    expect(checks(), 1);
    expect(server.calls, hasLength(2));
    expect(server.rows('books'), isEmpty);
    expect(phone.entitlements.current, Entitlement.lifetime);
    expect(await phone.titles(), {'Dune'});
  });

  for (final status in [429, 502, 503]) {
    test('a check that answers $status is tried again next time', () async {
      server
        ..bought = true
        ..checkFails = status;
      expect(await phone.run(), SyncStatus.failed);
      expect(phone.entitlements.current, Entitlement.lifetime);

      server.checkFails = null;
      expect(await phone.run(), SyncStatus.synced);
      expect(server.rows('books'), hasLength(1));
    });
  }

  test('other failures do not ask about the purchase', () async {
    final tried = <String>[];
    phone.connection
      ..online = false
      ..before = tried.add;
    expect(await phone.run(), SyncStatus.offline);

    expect(tried, hasLength(1));
  });
}
