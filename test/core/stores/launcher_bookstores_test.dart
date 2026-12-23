import 'dart:convert';
import 'dart:ui';

import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/launcher_bookstores.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/fake_api.dart';

const String _path = LauncherBookstores.listPath;

Map<String, Object?> _item(String id, {String region = 'thailand'}) => {
  'id': id,
  'name': id.toUpperCase(),
  'region': region,
  'textUrl': 'https://$id.example/s?q={title}',
  'isbnUrl': null,
  'affiliateUrl': 'https://go.example/r?to={url}',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  Future<LauncherBookstores> load(List<Locale> locales) =>
      LauncherBookstores.load(deviceLocales: () => locales);

  test('follows the device until a region is chosen', () async {
    expect(
      (await load(const [Locale('en', 'TH')])).region,
      StoreRegion.thailand,
    );
    expect((await load(const [Locale('en', 'GB')])).region, StoreRegion.global);
  });

  test('puts the region stores first', () async {
    final thai = await load(const [Locale('th', 'TH')]);
    final global = await load(const [Locale('en', 'US')]);

    expect(thai.byRegion.first.region, StoreRegion.thailand);
    expect(global.byRegion.first.region, StoreRegion.global);
    expect(global.byRegion.toSet(), thai.byRegion.toSet());
  });

  test('keeps the chosen region across launches', () async {
    final stores = await load(const [Locale('th', 'TH')]);
    final changes = stores.watchRegion().take(2).toList();

    await stores.setRegion(StoreRegion.global);

    expect(await changes, [StoreRegion.thailand, StoreRegion.global]);
    expect((await load(const [Locale('th', 'TH')])).region, StoreRegion.global);
  });

  group('the list from the server', () {
    late FakeApi server;

    setUp(() => server = FakeApi());

    Future<LauncherBookstores> online() => LauncherBookstores.load(
      deviceLocales: () => const [Locale('th')],
      api: ApiClient(Uri.parse('https://api.example'), adapter: server),
    );

    void answer(List<Map<String, Object?>> items) =>
        server.answers['GET $_path'] = (_) =>
            (status: 200, body: {'items': items});

    Iterable<String> ids(LauncherBookstores stores) =>
        stores.stores.map((store) => store.id);

    test(
      'replaces the built-in list and is asked for without a token',
      () async {
        answer([_item('b'), _item('a', region: 'global')]);
        final stores = await online();
        expect(stores.stores, defaultBookStores);

        await stores.refresh();

        expect(ids(stores), ['b', 'a']);
        expect(
          stores.stores.first,
          const BookStore(
            id: 'b',
            name: 'B',
            region: StoreRegion.thailand,
            textUrl: 'https://b.example/s?q={title}',
            affiliateUrl: 'https://go.example/r?to={url}',
          ),
        );
        expect(server.calls.single.bearer, isNull);
      },
    );

    test('is still there offline at the next launch', () async {
      answer([_item('a')]);
      await (await online()).refresh();
      server.answers['GET $_path'] = (_) => offline();

      final next = await online();
      await next.refresh();

      expect(ids(next), ['a']);
    });

    test('drops a store that was turned off, and may be empty', () async {
      answer([_item('a'), _item('b')]);
      final stores = await online();
      await stores.refresh();

      answer([_item('b')]);
      await stores.refresh();
      expect(ids(stores), ['b']);

      answer([]);
      await stores.refresh();
      expect(stores.stores, isEmpty);
      expect((await online()).stores, isEmpty);
    });

    test('leaves out a store of a region this app does not know', () async {
      answer([_item('a'), _item('m', region: 'mars')]);
      final stores = await online();

      await stores.refresh();

      expect(ids(stores), ['a']);
      expect(ids(await online()), ['a']);
    });

    for (final (name, broken) in <(String, ApiAnswer Function())>[
      ('no connection', offline),
      ('a server error', () => (status: 500, body: null)),
      ('a rate limit', () => (status: 429, body: null)),
      (
        'an answer that makes no sense',
        () => (
          status: 200,
          body: {
            'items': [
              {'id': 'a'},
            ],
          },
        ),
      ),
    ]) {
      test('keeps the last list after $name', () async {
        answer([_item('a')]);
        final stores = await online();
        await stores.refresh();
        server.answers['GET $_path'] = (_) => broken();

        await stores.refresh();

        expect(ids(stores), ['a']);
        expect(ids(await online()), ['a']);
      });

      test('uses the built-in list after $name the first time', () async {
        server.answers['GET $_path'] = (_) => broken();
        final stores = await online();

        await stores.refresh();

        expect(stores.stores, defaultBookStores);
      });
    }

    test(
      'falls back to the built-in list when the saved one is broken',
      () async {
        for (final saved in [
          '{',
          '[]',
          jsonEncode({'items': 1}),
        ]) {
          await SharedPreferencesAsync().setString(
            LauncherBookstores.listKey,
            saved,
          );
          expect((await online()).stores, defaultBookStores, reason: saved);
        }
      },
    );

    testWidgets('is asked for at launch and on every return', (tester) async {
      answer([_item('a')]);
      final stores = await online();
      stores.start();
      addTearDown(stores.close);
      await tester.pump(const Duration(seconds: 1));
      expect(server.lines, ['GET $_path']);

      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump(const Duration(seconds: 1));
      expect(server.lines, hasLength(2));
    });

    testWidgets('is never asked for without a server', (tester) async {
      final stores = await load(const [Locale('th')]);
      stores.start();
      await tester.pump(const Duration(seconds: 1));

      expect(stores.stores, defaultBookStores);
    });
  });
}
