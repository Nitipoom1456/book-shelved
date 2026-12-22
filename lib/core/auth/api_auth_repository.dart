import 'dart:async';
import 'dart:convert';

import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/api/generated/models/session.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/auth/auth_config.dart';
import 'package:book_shelved/core/auth/auth_repository.dart';
import 'package:book_shelved/core/auth/sign_in_plugins.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

typedef _Saved = ({Account user, String refreshToken});

class ApiAuthRepository implements AuthRepository {
  new _(this._config, this._plugins, this._storage, HttpClientAdapter? adapter)
    : _public = ApiClient(_config.api ?? Uri(), adapter: adapter) {
    _private = ApiClient(
      _config.api ?? Uri(),
      adapter: adapter,
      accessToken: accessToken,
    );
  }

  static Future<ApiAuthRepository> load(
    AuthConfig config, {
    SignInPlugins? plugins,
    FlutterSecureStorage storage = const FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
    HttpClientAdapter? adapter,
  }) async {
    final auth = ApiAuthRepository._(
      config,
      plugins ?? DeviceSignInPlugins(config),
      storage,
      adapter,
    );
    if (config.providers.isNotEmpty) await auth._restore();
    return auth;
  }

  static const storageKey = 'session';
  static const _signedOut = ApiProblem(status: 401);

  final AuthConfig _config;
  final SignInPlugins _plugins;
  final FlutterSecureStorage _storage;
  final ApiClient _public;
  late final ApiClient _private;
  final _changes = StreamController<Account?>.broadcast();

  _Saved? _session;
  String? _access;
  Future<String>? _refreshing;

  @override
  Set<SignInProvider> get providers => _config.providers;

  @override
  Account? get user => _session?.user;

  @override
  Stream<Account?> watchUser() => watchValue(() => user, _changes.stream);

  @override
  Future<bool> signIn(SignInProvider provider) async {
    final (path, body) = switch (provider) {
      SignInProvider.apple => (
        '/v1/auth/apple',
        (await _plugins.apple())?.toJson(),
      ),
      SignInProvider.google => (
        '/v1/auth/google',
        (await _plugins.google())?.toJson(),
      ),
    };
    if (body == null) return false;
    final session = await _public.post(path, body, read: Session.fromJson);
    final saved = _savedFrom(session);
    await _save(saved);
    _session = saved;
    _access = session.accessToken;
    _changes.add(user);
    return true;
  }

  @override
  Future<void> signOut() async {
    final ended = _session;
    if (ended == null) return;
    unawaited(
      _quietly(
        () => _public.postOnly('/v1/auth/logout', {
          'refreshToken': ended.refreshToken,
        }),
      ),
    );
    unawaited(_quietly(_plugins.forget));
    await _end();
  }

  @override
  Future<void> deleteAccount() async {
    await _private.delete('/v1/me');
    unawaited(_quietly(_plugins.forget));
    await _end();
  }

  Future<String> accessToken({String? rejected}) async {
    if (_access case final access? when access != rejected) return access;
    return await (_refreshing ??= _refresh().whenComplete(
      () => _refreshing = null,
    ));
  }

  Future<String> _refresh() async {
    final before = _session;
    if (before == null) throw _signedOut;
    final Session next;
    try {
      next = await _public.post('/v1/auth/refresh', {
        'refreshToken': before.refreshToken,
      }, read: Session.fromJson);
    } on ApiProblem catch (problem) {
      if (problem.isUnauthorized && identical(_session, before)) await _end();
      rethrow;
    }
    if (!identical(_session, before)) throw _signedOut;
    final saved = _savedFrom(next);
    final written = await _quietly(() => _save(saved));
    if (!identical(_session, before)) {
      await _save(_session);
      throw _signedOut;
    }
    if (written) _session = saved;
    return _access = next.accessToken;
  }

  Future<void> _end() async {
    _session = null;
    _access = null;
    _changes.add(null);
    await _quietly(() => _save(null));
  }

  Future<void> _restore() => _quietly(() async {
    final saved = await _storage.read(key: storageKey);
    if (saved == null) return;
    final json = jsonDecode(saved) as Map<String, Object?>;
    _session = (
      user: Account(
        id: json['id']! as String,
        provider: SignInProvider.values.byName(json['provider']! as String),
      ),
      refreshToken: json['refreshToken']! as String,
    );
  });

  Future<void> _save(_Saved? session) => session == null
      ? _storage.delete(key: storageKey)
      : _storage.write(
          key: storageKey,
          value: jsonEncode({
            'id': session.user.id,
            'provider': session.user.provider.name,
            'refreshToken': session.refreshToken,
          }),
        );

  static _Saved _savedFrom(Session session) => (
    user: Account(
      id: session.user.id,
      provider: SignInProvider.values.byName(session.user.provider.value),
    ),
    refreshToken: session.refreshToken,
  );

  static Future<bool> _quietly(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on Object {
      return false;
    }
  }
}
