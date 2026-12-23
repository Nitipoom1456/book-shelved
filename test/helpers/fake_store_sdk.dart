import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeStoreSdk {
  new() {
    _messenger.setMockMethodCallHandler(_channel, _answer);
  }

  static const _channel = MethodChannel('purchases_flutter');
  static const _anonymous = r'$RCAnonymousID:1';

  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final calls = <String>[];
  final owners = <String>{};
  final errors = <String, int>{};
  final waits = <String, Completer<void>>{};
  String user = _anonymous;
  bool hasOffer = true;
  bool grants = true;

  void remove() => _messenger.setMockMethodCallHandler(_channel, null);

  Future<void> update(String user, {required bool lifetime}) =>
      _messenger.handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(
          MethodCall(
            'Purchases-CustomerInfoUpdated',
            _info(user, lifetime: lifetime),
          ),
        ),
        (_) {},
      );

  Future<Object?> _answer(MethodCall call) async {
    final arguments = switch (call.arguments) {
      final Map<Object?, Object?> map => map,
      _ => const <Object?, Object?>{},
    };
    calls.add(switch (call.method) {
      'setupPurchases' => 'setup ${arguments['appUserId']}',
      'logIn' => 'logIn ${arguments['appUserID']}',
      final other => other,
    });
    await waits[call.method]?.future;
    if (errors[call.method] case final code?) {
      throw PlatformException(code: '$code');
    }
    switch (call.method) {
      case 'setupPurchases':
        user = arguments['appUserId'] as String? ?? _anonymous;
        return null;
      case 'logIn':
        user = arguments['appUserID']! as String;
        return {'customerInfo': _current, 'created': false};
      case 'logOut':
        user = _anonymous;
        return _current;
      case 'getCustomerInfo' || 'restorePurchases':
        return _current;
      case 'getOfferings':
        return _offerings;
      case 'purchasePackage':
        if (grants) owners.add(user);
        return {
          'customerInfo': _current,
          'productIdentifier': 'lifetime',
          'transaction': {
            'transactionIdentifier': 't1',
            'productIdentifier': 'lifetime',
            'purchaseDate': '2026-12-23T00:00:00Z',
          },
        };
      default:
        return null;
    }
  }

  Map<String, Object?> get _current =>
      _info(user, lifetime: owners.contains(user));

  static Map<String, Object?> _info(String user, {required bool lifetime}) {
    final entitlements = {
      if (lifetime)
        'lifetime': {
          'identifier': 'lifetime',
          'isActive': true,
          'willRenew': false,
          'latestPurchaseDate': '2026-12-23T00:00:00Z',
          'originalPurchaseDate': '2026-12-23T00:00:00Z',
          'productIdentifier': 'lifetime',
          'isSandbox': true,
          'ownershipType': 'PURCHASED',
          'store': 'APP_STORE',
          'periodType': 'NORMAL',
          'verification': 'NOT_REQUESTED',
        },
    };
    return {
      'entitlements': {
        'all': entitlements,
        'active': entitlements,
        'verification': 'NOT_REQUESTED',
      },
      'allPurchaseDates': <String, Object?>{},
      'activeSubscriptions': <String>[],
      'allPurchasedProductIdentifiers': <String>[],
      'nonSubscriptionTransactions': <Object?>[],
      'firstSeen': '2026-12-23T00:00:00Z',
      'originalAppUserId': user,
      'allExpirationDates': <String, Object?>{},
      'requestDate': '2026-12-23T00:00:00Z',
    };
  }

  Map<String, Object?> get _offerings {
    const context = {'offeringIdentifier': 'default'};
    const package = {
      'identifier': r'$rc_lifetime',
      'packageType': 'LIFETIME',
      'presentedOfferingContext': context,
      'product': {
        'identifier': 'lifetime',
        'description': '',
        'title': 'Lifetime',
        'price': 399,
        'priceString': '฿399.00',
        'currencyCode': 'THB',
      },
    };
    final offering = {
      'identifier': 'default',
      'serverDescription': '',
      'metadata': <String, Object>{},
      'availablePackages': [if (hasOffer) package],
      'lifetime': hasOffer ? package : null,
    };
    return {
      'all': {'default': offering},
      'current': offering,
    };
  }
}
