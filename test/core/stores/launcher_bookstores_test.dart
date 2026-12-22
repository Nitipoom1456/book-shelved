import 'dart:ui';

import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/launcher_bookstores.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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
}
