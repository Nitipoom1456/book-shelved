import 'dart:async';
import 'dart:convert';

import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/api/generated/models/apple_sign_in.dart';
import 'package:book_shelved/core/api/generated/models/google_sign_in.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/auth/api_auth_repository.dart';
import 'package:book_shelved/core/auth/auth_config.dart';
import 'package:book_shelved/core/auth/sign_in_plugins.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';

class _FakePlugins implements SignInPlugins {
  bool cancelled = false;
  int forgotten = 0;

  @override
  Future<AppleSignIn?> apple() async => cancelled
      ? null
      : const AppleSignIn(idToken: 'id', authorizationCode: 'c', nonce: 'n');

  @override
  Future<GoogleSignIn?> google() async =>
      cancelled ? null : const GoogleSignIn(idToken: 'id', nonce: 'n');

  @override
  Future<void> forget() async => forgotten++;
}

class _FakeStorage extends Fake implements FlutterSecureStorage {
  final values = <String, String>{};
  bool refuses = false;
  Completer<void>? writing;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String;
    return switch (invocation.memberName) {
      #read => _read(key),
      #write => _write(key, invocation.namedArguments[#value]! as String),
      #delete => _delete(key),
      _ => super.noSuchMethod(invocation),
    };
  }

  Future<String?> _read(String key) async {
    _check();
    return values[key];
  }

  Future<void> _write(String key, String value) async {
    _check();
    await writing?.future;
    values[key] = value;
  }

  Future<void> _delete(String key) async {
    _check();
    values.remove(key);
  }

  void _check() {
    if (refuses) throw PlatformException(code: 'locked');
  }
}

Map<String, Object?> _session(
  int n, {
  List<String> providers = const ['apple'],
}) => {
  'accessToken': 'access-$n',
  'expiresIn': 900,
  'refreshToken': 'refresh-$n',
  'user': {'id': 'u1', 'providers': providers},
};

const _account = Account(id: 'u1', providers: {SignInProvider.apple});

const _both = Account(
  id: 'u1',
  providers: {SignInProvider.apple, SignInProvider.google},
);

TypeMatcher<ApiProblem> _problem(int status) =>
    isA<ApiProblem>().having((p) => p.status, 'status', status);

void main() {
  late FakeApi api;
  late _FakePlugins plugins;
  late _FakeStorage storage;

  final config = AuthConfig(
    api: Uri.parse('https://api.example'),
    appleServiceId: 'service',
    googleServerClientId: 'server',
    googleIosClientId: 'ios',
  );

  setUp(() {
    plugins = _FakePlugins();
    storage = _FakeStorage();
    api = FakeApi();
    api.answers['POST /v1/auth/apple'] = (_) =>
        (status: 200, body: _session(1));
    api.answers['POST /v1/auth/logout'] = (_) => (status: 204, body: null);
  });

  Future<ApiAuthRepository> load([AuthConfig? other]) => ApiAuthRepository.load(
    other ?? config,
    plugins: plugins,
    storage: storage,
    adapter: api,
  );

  Future<ApiAuthRepository> signedIn() async {
    final auth = await load();
    await auth.signIn(SignInProvider.apple);
    api.calls.clear();
    return auth;
  }

  Map<String, Object?>? stored() =>
      switch (storage.values[ApiAuthRepository.storageKey]) {
        final text? => jsonDecode(text) as Map<String, Object?>,
        null => null,
      };

  test('signing in keeps the session but never the access token', () async {
    final auth = await load();
    final users = <Account?>[];
    final watching = auth.watchUser().listen(users.add);

    expect(await auth.signIn(SignInProvider.apple), isTrue);
    await pumpEventQueue();

    expect(api.calls.single.body, {
      'idToken': 'id',
      'authorizationCode': 'c',
      'nonce': 'n',
    });
    expect(users, [null, _account]);
    expect(stored(), {
      'id': 'u1',
      'providers': ['apple'],
      'refreshToken': 'refresh-1',
    });
    await watching.cancel();
  });

  test('cancelling the sign-in calls nothing', () async {
    plugins.cancelled = true;
    final auth = await load();

    expect(await auth.signIn(SignInProvider.google), isFalse);
    expect(auth.user, isNull);
    expect(api.calls, isEmpty);
  });

  test('a refused sign-in stays signed out', () async {
    api.answers['POST /v1/auth/apple'] = (_) =>
        (status: 502, body: {'type': 'about:blank'});
    final auth = await load();

    await expectLater(
      auth.signIn(SignInProvider.apple),
      throwsA(_problem(502)),
    );
    expect(auth.user, isNull);
    expect(stored(), isNull);
  });

  test('an answer that is not a session is a problem', () async {
    api.answers['POST /v1/auth/apple'] = (_) => (status: 200, body: 'hello');
    final auth = await load();

    await expectLater(
      auth.signIn(SignInProvider.apple),
      throwsA(_problem(200)),
    );
  });

  test('the next launch is signed in without calling the server', () async {
    await signedIn();

    final auth = await load();

    expect(auth.user, _account);
    expect(api.calls, isEmpty);
  });

  test('unreadable storage starts signed out', () async {
    await signedIn();
    storage.refuses = true;

    expect((await load()).user, isNull);

    storage
      ..refuses = false
      ..values[ApiAuthRepository.storageKey] = '{"id": 1}';
    expect((await load()).user, isNull);
  });

  test('without an API nothing is offered and storage is not read', () async {
    await signedIn();

    final auth = await load(
      const AuthConfig(
        api: null,
        appleServiceId: 'service',
        googleServerClientId: 'server',
        googleIosClientId: 'ios',
      ),
    );

    expect(auth.providers, isEmpty);
    expect(auth.user, isNull);
  });

  group('refreshing', () {
    test('two calls at once share one refresh', () async {
      await signedIn();
      final auth = await load();
      final answer = Completer<ApiAnswer>();
      api.answers['POST /v1/auth/refresh'] = (_) => answer.future;

      final both = Future.wait([auth.accessToken(), auth.accessToken()]);
      await pumpEventQueue();
      answer.complete((status: 200, body: _session(2)));

      expect(await both, ['access-2', 'access-2']);
      expect(api.calls.single.body, {'refreshToken': 'refresh-1'});
      expect(stored()!['refreshToken'], 'refresh-2');
      expect(await auth.accessToken(), 'access-2');
      expect(api.calls, hasLength(1));
    });

    for (final (name, status, answer) in [
      ('a rate limit', 429, () => (status: 429, body: null)),
      ('a server error', 503, () => (status: 503, body: null)),
      ('no connection', ApiProblem.unreachable, offline),
    ]) {
      test('$name keeps the session', () async {
        final auth = await signedIn();
        api.answers['POST /v1/auth/refresh'] = (_) => answer();

        await expectLater(
          auth.accessToken(rejected: 'access-1'),
          throwsA(_problem(status)),
        );
        expect(auth.user, _account);
        expect(stored()!['refreshToken'], 'refresh-1');

        api.answers['POST /v1/auth/refresh'] = (_) =>
            (status: 200, body: _session(2));
        expect(await auth.accessToken(rejected: 'access-1'), 'access-2');
      });
    }

    test('a refused refresh signs out', () async {
      final auth = await signedIn();
      api.answers['POST /v1/auth/refresh'] = (_) => (status: 401, body: null);

      await expectLater(
        auth.accessToken(rejected: 'access-1'),
        throwsA(_problem(401)),
      );
      expect(auth.user, isNull);
      expect(stored(), isNull);
    });

    test('the old token stays in use when the new one is not saved', () async {
      final auth = await signedIn();
      api.answers['POST /v1/auth/refresh'] = (_) =>
          (status: 200, body: _session(2));
      storage.refuses = true;

      expect(await auth.accessToken(rejected: 'access-1'), 'access-2');

      await auth.accessToken(rejected: 'access-2');
      expect(api.calls.last.body, {'refreshToken': 'refresh-1'});
    });

    test('signing out during the request is final', () async {
      final auth = await signedIn();
      final answer = Completer<ApiAnswer>();
      api.answers['POST /v1/auth/refresh'] = (_) => answer.future;

      final refresh = auth.accessToken(rejected: 'access-1');
      final refused = expectLater(refresh, throwsA(_problem(401)));
      await pumpEventQueue();
      await auth.signOut();
      answer.complete((status: 200, body: _session(2)));

      await refused;
      expect(auth.user, isNull);
      expect(stored(), isNull);
    });

    test('signing out while the new token is saved is final', () async {
      final auth = await signedIn();
      api.answers['POST /v1/auth/refresh'] = (_) =>
          (status: 200, body: _session(2));
      storage.writing = Completer<void>();

      final refresh = auth.accessToken(rejected: 'access-1');
      final refused = expectLater(refresh, throwsA(_problem(401)));
      await pumpEventQueue();
      await auth.signOut();
      storage.writing!.complete();

      await refused;
      expect(auth.user, isNull);
      expect(stored(), isNull);
    });
  });

  test(
    'a session saved before accounts had two sign-ins still opens',
    () async {
      storage.values[ApiAuthRepository.storageKey] = jsonEncode({
        'id': 'u1',
        'provider': 'apple',
        'refreshToken': 'refresh-1',
      });

      expect((await load()).user, _account);
    },
  );

  group('adding a sign-in', () {
    const line = 'POST /v1/me/sign-ins/google';
    const linked = (
      status: 200,
      body: {
        'id': 'u1',
        'providers': ['apple', 'google'],
      },
    );

    test('keeps both and still opens at the next launch', () async {
      final auth = await signedIn();
      final users = <Account?>[];
      final watching = auth.watchUser().listen(users.add);
      api.answers[line] = (_) => linked;

      expect(await auth.link(SignInProvider.google), isTrue);
      await pumpEventQueue();

      expect(api.calls.single.line, line);
      expect(api.calls.single.body, {'idToken': 'id', 'nonce': 'n'});
      expect(api.calls.single.bearer, 'Bearer access-1');
      expect(users, [_account, _both]);
      expect(stored(), {
        'id': 'u1',
        'providers': ['apple', 'google'],
        'refreshToken': 'refresh-1',
      });
      expect((await load()).user, _both);
      await watching.cancel();
    });

    test('keeps a refresh token that changed on the way', () async {
      final auth = await signedIn();
      api.answers['POST /v1/auth/refresh'] = (_) =>
          (status: 200, body: _session(2));
      api.answers[line] = (call) =>
          call.bearer == 'Bearer access-2' ? linked : (status: 401, body: null);

      await auth.link(SignInProvider.google);

      expect(auth.user, _both);
      expect(stored()!['refreshToken'], 'refresh-2');
    });

    test('waits for a refresh that is under way', () async {
      final auth = await signedIn();
      final refreshed = Completer<ApiAnswer>();
      api.answers['POST /v1/auth/refresh'] = (_) => refreshed.future;
      api.answers[line] = (_) => linked;

      final token = auth.accessToken(rejected: 'access-1');
      final linking = auth.link(SignInProvider.google);
      await pumpEventQueue();
      refreshed.complete((status: 200, body: _session(2)));

      expect(await token, 'access-2');
      await linking;
      expect(auth.user, _both);
      expect(stored()!['refreshToken'], 'refresh-2');
    });

    test('cancelling calls nothing', () async {
      final auth = await signedIn();
      plugins.cancelled = true;

      expect(await auth.link(SignInProvider.google), isFalse);
      expect(api.calls, isEmpty);
    });

    test('a refusal changes nothing', () async {
      final auth = await signedIn();
      final before = stored();
      api.answers[line] = (_) => (
        status: 409,
        body: {
          'type': ApiProblem.signInTaken,
          'title': 'Conflict',
          'status': 409,
          'detail': null,
          'requestId': 'r',
        },
      );

      await expectLater(
        auth.link(SignInProvider.google),
        throwsA(
          _problem(409).having((p) => p.type, 'type', ApiProblem.signInTaken),
        ),
      );
      expect(auth.user, _account);
      expect(stored(), before);
    });

    test('signing out on the way is final', () async {
      final auth = await signedIn();
      final answer = Completer<ApiAnswer>();
      api.answers[line] = (_) => answer.future;

      final refused = expectLater(
        auth.link(SignInProvider.google),
        throwsA(_problem(401)),
      );
      await pumpEventQueue();
      await auth.signOut();
      answer.complete(linked);

      await refused;
      expect(auth.user, isNull);
      expect(stored(), isNull);
    });

    test('on another phone shows here after a refresh', () async {
      final auth = await signedIn();
      final users = <Account?>[];
      final watching = auth.watchUser().listen(users.add);
      api.answers['POST /v1/auth/refresh'] = (_) =>
          (status: 200, body: _session(2, providers: ['apple', 'google']));

      await auth.accessToken(rejected: 'access-1');
      await auth.accessToken(rejected: 'access-2');
      await pumpEventQueue();

      expect(users, [_account, _both]);
      await watching.cancel();
    });
  });

  group('signing out', () {
    test('ends the session on the server and forgets Google', () async {
      final auth = await signedIn();

      await auth.signOut();
      await pumpEventQueue();

      expect(auth.user, isNull);
      expect(stored(), isNull);
      expect(api.calls.single.line, 'POST /v1/auth/logout');
      expect(api.calls.single.body, {'refreshToken': 'refresh-1'});
      expect(plugins.forgotten, 1);
    });

    test('works offline', () async {
      final auth = await signedIn();
      api.answers['POST /v1/auth/logout'] = (_) => offline();

      await auth.signOut();
      await pumpEventQueue();

      expect(auth.user, isNull);
      expect(stored(), isNull);
    });
  });

  group('deleting the account', () {
    test('asks the server with the access token, then signs out', () async {
      final auth = await signedIn();
      api.answers['DELETE /v1/me'] = (_) => (status: 204, body: null);

      await auth.deleteAccount();

      expect(api.calls.single.bearer, 'Bearer access-1');
      expect(auth.user, isNull);
      expect(stored(), isNull);
    });

    test('refreshes an access token that ran out and tries again', () async {
      final auth = await signedIn();
      api.answers['POST /v1/auth/refresh'] = (_) =>
          (status: 200, body: _session(2));
      api.answers['DELETE /v1/me'] = (call) =>
          (status: call.bearer == 'Bearer access-2' ? 204 : 401, body: null);

      await auth.deleteAccount();

      expect(api.lines, [
        'DELETE /v1/me',
        'POST /v1/auth/refresh',
        'DELETE /v1/me',
      ]);
      expect(auth.user, isNull);
    });

    for (final (name, status, answer) in [
      ('a server error', 500, () => (status: 500, body: null)),
      ('no connection', ApiProblem.unreachable, offline),
    ]) {
      test('$name stays signed in', () async {
        final auth = await signedIn();
        api.answers['DELETE /v1/me'] = (_) => answer();

        await expectLater(auth.deleteAccount(), throwsA(_problem(status)));
        expect(auth.user, _account);
        expect(stored(), isNotNull);
      });
    }

    test('an ended session signs out and says it did not finish', () async {
      final auth = await signedIn();
      api.answers['DELETE /v1/me'] = (_) => (status: 401, body: null);
      api.answers['POST /v1/auth/refresh'] = (_) => (status: 401, body: null);

      await expectLater(auth.deleteAccount(), throwsA(_problem(401)));
      expect(auth.user, isNull);
    });
  });

  test('only a complete setup offers a provider', () {
    AuthConfig setup({
      String apple = '',
      String server = '',
      String ios = '',
    }) => AuthConfig(
      api: Uri.parse('https://api.example'),
      appleServiceId: apple,
      googleServerClientId: server,
      googleIosClientId: ios,
    );

    expect(setup().providers, isEmpty);
    expect(setup(apple: 'a').providers, {SignInProvider.apple});
    expect(setup(server: 's').providers, isEmpty);
    expect(setup(server: 's', ios: 'i').providers, {SignInProvider.google});
  });

  test('a release build talks only to https', () {
    expect(AuthConfig.apiFrom(''), isNull);
    expect(AuthConfig.apiFrom('http://10.0.2.2:8080', release: true), isNull);
    expect(AuthConfig.apiFrom('http://10.0.2.2:8080'), isNotNull);
    expect(AuthConfig.apiFrom('https://a.example', release: true), isNotNull);
  });

  test('the nonce is hashed the way the server compares it', () {
    expect(
      DeviceSignInPlugins.nonceHash('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });
}
