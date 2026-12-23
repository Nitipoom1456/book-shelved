import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/api/generated/models/bookstore_list.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

final class LauncherBookstores extends Bookstores {
  new(this._prefs, {required this.deviceLocales, this._api})
    : _stores = _saved(_prefs.getString(listKey));

  static const listPath = '/v1/config/stores';
  static const listKey = 'store_list';
  static const _regionKey = 'store_region';

  static Future<LauncherBookstores> load({
    List<Locale> Function()? deviceLocales,
    ApiClient? api,
  }) async => LauncherBookstores(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_regionKey, listKey},
      ),
    ),
    deviceLocales: deviceLocales ?? () => PlatformDispatcher.instance.locales,
    api: api,
  );

  final SharedPreferencesWithCache _prefs;
  final List<Locale> Function() deviceLocales;
  final ApiClient? _api;
  final _changes = StreamController<StoreRegion>.broadcast();
  AppLifecycleListener? _lifecycle;
  List<BookStore> _stores;

  void start() {
    if (_api == null) return;
    refresh().ignore();
    _lifecycle = AppLifecycleListener(onResume: () => refresh().ignore());
  }

  void close() => _lifecycle?.dispose();

  Future<void> refresh() async {
    final BookstoreList list;
    try {
      list = await _api!.get(listPath, read: BookstoreList.fromJson);
    } on ApiProblem {
      return;
    }
    _stores = _known(list);
    await _prefs.setString(listKey, jsonEncode(list.toJson()));
  }

  static List<BookStore> _saved(String? list) {
    if (list == null) return defaultBookStores;
    try {
      return _known(
        BookstoreList.fromJson(jsonDecode(list) as Map<String, Object?>),
      );
    } on Object {
      return defaultBookStores;
    }
  }

  static List<BookStore> _known(BookstoreList list) => [
    for (final store in list.items)
      if (StoreRegion.values.asNameMap().containsKey(store.region))
        BookStore.fromJson(store.toJson()),
  ];

  @override
  List<BookStore> get stores => _stores;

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
