import 'dart:ui';

import 'package:book_shelved/core/stores/book_store.dart';

abstract base class Bookstores {
  List<BookStore> get stores;

  StoreRegion get region;

  Stream<StoreRegion> watchRegion();

  Future<void> setRegion(StoreRegion region);

  Future<bool> open(Uri link);

  List<BookStore> get byRegion => [
    ...stores.where((store) => store.region == region),
    ...stores.where((store) => store.region != region),
  ];

  bool readsThai(Locale appLocale) =>
      appLocale.languageCode == 'th' || region == StoreRegion.thailand;

  static StoreRegion regionOf(List<Locale> locales) =>
      locales.any(
        (locale) => locale.countryCode == 'TH' || locale.languageCode == 'th',
      )
      ? StoreRegion.thailand
      : StoreRegion.global;
}
