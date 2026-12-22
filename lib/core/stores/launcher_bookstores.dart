import 'dart:async';
import 'dart:ui';

import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

final class LauncherBookstores extends Bookstores {
  new(this._prefs, {required this.deviceLocales});

  static const _regionKey = 'store_region';

  static Future<LauncherBookstores> load({
    List<Locale> Function()? deviceLocales,
  }) async => LauncherBookstores(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_regionKey},
      ),
    ),
    deviceLocales: deviceLocales ?? () => PlatformDispatcher.instance.locales,
  );

  final SharedPreferencesWithCache _prefs;
  final List<Locale> Function() deviceLocales;
  final _changes = StreamController<StoreRegion>.broadcast();

  @override
  List<BookStore> get stores => defaultBookStores;

  @override
  StoreRegion get region =>
      StoreRegion.values.asNameMap()[_prefs.getString(_regionKey)] ??
      Bookstores.regionOf(deviceLocales());

  @override
  Stream<StoreRegion> watchRegion() =>
      watchValue(() => region, _changes.stream);

  @override
  Future<void> setRegion(StoreRegion region) async {
    await _prefs.setString(_regionKey, region.name);
    _changes.add(region);
  }

  @override
  Future<bool> open(Uri link) async =>
      await _launch(link, LaunchMode.externalNonBrowserApplication) ||
      await _launch(link, LaunchMode.externalApplication);

  static Future<bool> _launch(Uri link, LaunchMode mode) async {
    try {
      return await launchUrl(link, mode: mode);
    } on PlatformException {
      return false;
    }
  }
}
