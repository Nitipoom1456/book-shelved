import 'dart:async';

import 'package:book_shelved/core/auth/auth_repository.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class RevenueCatEntitlementService extends EntitlementService
    implements LifetimeShop {
  new _(this._auth, this._apiKey, this._prefs)
    : _owner = _prefs.getString(ownerKey);

  static Future<RevenueCatEntitlementService> load(
    AuthRepository auth, {
    required String apiKey,
  }) async => RevenueCatEntitlementService._(
    auth,
    apiKey,
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {ownerKey},
      ),
    ),
  );

  static String keyFromEnvironment() => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => const String.fromEnvironment('REVENUECAT_IOS_KEY'),
    TargetPlatform.android => const String.fromEnvironment(
      'REVENUECAT_ANDROID_KEY',
    ),
    _ => '',
  };

  static const ownerKey = 'lifetime_owner';
  static const entitlement = 'lifetime';

  final AuthRepository _auth;
  final String _apiKey;
  final SharedPreferencesWithCache _prefs;
  final _changes = StreamController<Entitlement>.broadcast();
  StreamSubscription<Object?>? _users;
  AppLifecycleListener? _lifecycle;
  Future<void> _lastTurn = Future.value();
  String? _owner;
  String? _identified;
  bool _configured = false;

  String? get _user => _auth.user?.id;

  @override
  Entitlement get current => switch (_user) {
    final user? when user == _owner => Entitlement.lifetime,
    _ => Entitlement.free,
  };

  @override
  Stream<Entitlement> watch() =>
      watchValue(() => current, _changes.stream).distinct();

  void start() {
    Purchases.addCustomerInfoUpdateListener(_updated);
    _users = _auth.watchUser().listen((_) {
      _changes.add(current);
      _identify().ignore();
    });
    _lifecycle = AppLifecycleListener(onResume: () => _identify().ignore());
  }

  @override
  Future<void> close() async {
    Purchases.removeCustomerInfoUpdateListener(_updated);
    _lifecycle?.dispose();
    await _users?.cancel();
    await _changes.close();
  }

  @override
  bool get isOpen => true;

  @override
  Future<String?> price() async {
    try {
      await _identify(browsing: true);
      return (await _package())?.storeProduct.priceString;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<PurchaseOutcome> buy() => _asOwner(() async {
    final package = await _package();
    if (package == null) return PurchaseOutcome.failed;
    try {
      final bought = await Purchases.purchase(PurchaseParams.package(package));
      return _outcome(bought.customerInfo, or: PurchaseOutcome.failed);
    } on PlatformException catch (error) {
      if (PurchasesErrorHelper.getErrorCode(error) !=
          PurchasesErrorCode.productAlreadyPurchasedError) {
        rethrow;
      }
      return await _restored();
    }
  });

  @override
  Future<PurchaseOutcome> restore() => _asOwner(_restored);

  Future<PurchaseOutcome> _restored() async => _outcome(
    await Purchases.restorePurchases(),
    or: PurchaseOutcome.nothingToRestore,
  );

  Future<PurchaseOutcome> _asOwner(
    Future<PurchaseOutcome> Function() action,
  ) async {
    if (_user == null) return PurchaseOutcome.failed;
    try {
      await _identify();
      await Purchases.invalidateCustomerInfoCache();
      final known = _outcome(
        await Purchases.getCustomerInfo(),
        or: PurchaseOutcome.failed,
      );
      return known == PurchaseOutcome.owned ? known : await action();
    } on PlatformException catch (error) {
      return switch (PurchasesErrorHelper.getErrorCode(error)) {
        PurchasesErrorCode.purchaseCancelledError => PurchaseOutcome.cancelled,
        PurchasesErrorCode.paymentPendingError => PurchaseOutcome.pending,
        PurchasesErrorCode.networkError ||
        PurchasesErrorCode.offlineConnectionError ||
        PurchasesErrorCode.productRequestTimeout => PurchaseOutcome.offline,
        _ => PurchaseOutcome.failed,
      };
    }
  }

  PurchaseOutcome _outcome(CustomerInfo info, {required PurchaseOutcome or}) {
    if (_user case final user? when user == _identified) _record(user, info);
    return current == Entitlement.lifetime ? PurchaseOutcome.owned : or;
  }

  Future<Package?> _package() async =>
      (await Purchases.getOfferings()).current?.lifetime;

  Future<void> _identify({bool browsing = false}) {
    final turn = _lastTurn.then((_) async {
      final user = _user;
      if (_configured ? user == _identified : user == null && !browsing) return;
      final info = await _switchTo(user);
      if (user != null && user == _user) _record(user, info);
    });
    _lastTurn = turn.then((_) {}, onError: (_) {});
    return turn;
  }

  Future<CustomerInfo> _switchTo(String? user) async {
    if (!_configured) {
      await Purchases.configure(
        PurchasesConfiguration(_apiKey)..appUserID = user,
      );
      _configured = true;
      _identified = user;
      return await Purchases.getCustomerInfo();
    }
    if (user == null) {
      _identified = null;
      return await Purchases.logOut();
    }
    final login = await Purchases.logIn(user);
    _identified = user;
    return login.customerInfo;
  }

  void _updated(CustomerInfo info) {
    if (_user case final user? when user == _identified) _record(user, info);
  }

  void _record(String user, CustomerInfo info) {
    final paid = info.entitlements.active.containsKey(entitlement);
    if (paid == (_owner == user)) return;
    _owner = paid ? user : null;
    (paid ? _prefs.setString(ownerKey, user) : _prefs.remove(ownerKey))
        .ignore();
    _changes.add(current);
  }
}
