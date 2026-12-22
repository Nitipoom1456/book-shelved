import 'dart:async';
import 'dart:math';

import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/api/generated/exports.dart' show PushResult;
import 'package:book_shelved/core/auth/auth_repository.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/pile_queries.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/core/sync/sync_tables.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';

typedef _Page = ({
  List<Future<void> Function()> apply,
  int cursor,
  bool hasMore,
});

class ApiSyncService implements SyncService {
  new({
    required this._database,
    required this._api,
    required this._auth,
    required this._entitlements,
  }) : _tables = SyncTable.of(_database);

  static const settle = Duration(seconds: 3);
  static const firstRetry = Duration(seconds: 30);
  static const longestRetry = Duration(minutes: 5);
  static const pushSize = 200;
  static const pullSize = 500;
  static const mostRefused = 10;
  static const _accountKey = 'account';

  final AppDatabase _database;
  final ApiClient _api;
  final AuthRepository _auth;
  final EntitlementService _entitlements;
  final List<SyncTable> _tables;
  final _refused = <(String, String), int>{};
  final _changes = StreamController<SyncStatus>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  AppLifecycleListener? _lifecycle;
  Timer? _settling;
  Timer? _retry;
  int _failures = 0;
  Future<void>? _running;
  bool _again = false;
  String? _syncedFor;
  SyncStatus _status = SyncStatus.off;

  String? get _account => _entitlements.canSync ? _auth.user?.id : null;

  @override
  SyncStatus get status => _status;

  @override
  Stream<SyncStatus> watchStatus() =>
      watchValue(() => _status, _changes.stream);

  void start() {
    _subscriptions.addAll([
      _auth.watchUser().listen((_) => _accessChanged()),
      _entitlements.watch().listen((_) => _accessChanged()),
      _database
          .tableUpdates(
            TableUpdateQuery.onAllTables([
              _database.piles,
              _database.books,
              _database.statusEvents,
              _database.exploreSwipes,
            ]),
          )
          .listen((_) => _edited()),
    ]);
    _lifecycle = AppLifecycleListener(onResume: () => _sync().ignore());
  }

  Future<void> close() async {
    _lifecycle?.dispose();
    _settling?.cancel();
    _retry?.cancel();
    await Future.wait([for (final one in _subscriptions) one.cancel()]);
    await _running;
    _retry?.cancel();
    await _changes.close();
  }

  @override
  Future<void> syncNow() {
    _refused.clear();
    return _sync();
  }

  void _accessChanged() {
    final account = _account;
    if (account == _syncedFor) return;
    _syncedFor = account;
    if (account == null) _retry?.cancel();
    _sync().ignore();
  }

  void _edited() {
    if (_account == null) return;
    _settling?.cancel();
    _settling = Timer(settle, () async {
      if (await _hasUnsent()) await _sync();
    });
  }

  Future<bool> _hasUnsent() async {
    for (final table in _tables) {
      if ((await _unsent(table)).isNotEmpty) return true;
    }
    return false;
  }

  Future<List<UnsentRow>> _unsent(SyncTable table) async => [
    for (final row in await table.unsent())
      if (_refused[(table.name, row.id)] != row.version) row,
  ];

  Future<void> _sync() {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _runs().whenComplete(() => _running = null);
  }

  Future<void> _runs() async {
    _retry?.cancel();
    var outcome = SyncStatus.off;
    do {
      _again = false;
      final account = _account;
      outcome = account == null ? SyncStatus.off : await _run(account);
    } while (_again);
    _failures = switch (outcome) {
      SyncStatus.offline || SyncStatus.failed => _failures + 1,
      _ => 0,
    };
    if (_failures > 0) {
      final wait = firstRetry * pow(2, min(_failures - 1, 10));
      _retry = Timer(
        wait < longestRetry ? wait : longestRetry,
        () => _sync().ignore(),
      );
    }
    _show(outcome);
  }

  Future<SyncStatus> _run(String account) async {
    _show(SyncStatus.syncing);
    try {
      await _belongTo(account);
      for (final table in _tables) {
        await _push(table, account);
        await _pull(table, account);
      }
      return _refused.isEmpty ? SyncStatus.synced : SyncStatus.failed;
    } on _AccountChanged {
      _again = _account != null;
      return SyncStatus.off;
    } on ApiProblem catch (problem) {
      if (_account == null) return SyncStatus.off;
      return problem.isUnreachable ? SyncStatus.offline : SyncStatus.failed;
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'sync'),
      );
      return SyncStatus.failed;
    }
  }

  Future<void> _belongTo(String account) => _database.transaction(() async {
    if (await _saved(_accountKey) == account) return;
    await _database.delete(_database.syncState).go();
    for (final table in _tables) {
      await table.markAllUnsent();
    }
    await _save(_accountKey, account);
  });

  Future<void> _push(SyncTable table, String account) async {
    final rows = await _unsent(table);
    for (var from = 0; from < rows.length; from += pushSize) {
      final to = min(from + pushSize, rows.length);
      await _send(table, rows.sublist(from, to), account);
    }
  }

  Future<void> _send(
    SyncTable table,
    List<UnsentRow> rows,
    String account,
  ) async {
    _stillFor(account);
    try {
      await _api.post('/v1/sync/${table.name}', [
        for (final row in rows) row.json,
      ], read: PushResult.fromJson);
    } on ApiProblem catch (problem) {
      if (problem.status != 400 && problem.status != 413) rethrow;
      if (rows.length > 1) {
        final half = rows.length ~/ 2;
        await _send(table, rows.sublist(0, half), account);
        return await _send(table, rows.sublist(half), account);
      }
      if (_refused.length >= mostRefused) rethrow;
      _refused[(table.name, rows.single.id)] = rows.single.version;
      return;
    }
    await _database.transaction(() async {
      _stillFor(account);
      for (final row in rows) {
        await table.markSent(row);
      }
    });
  }

  Future<void> _pull(SyncTable table, String account) async {
    final key = 'cursor/${table.name}';
    var cursor = int.parse(await _saved(key) ?? '0');
    var hasMore = true;
    while (hasMore) {
      _stillFor(account);
      final page = await _api.get<_Page>(
        '/v1/sync/${table.name}?cursor=$cursor&limit=$pullSize',
        read: (json) => (
          apply: [
            for (final item in json['items']! as List<Object?>)
              table.read(item! as Map<String, Object?>),
          ],
          cursor: json['nextCursor']! as int,
          hasMore: json['hasMore']! as bool,
        ),
      );
      if (page.cursor != cursor) {
        await _database.transaction(() async {
          _stillFor(account);
          for (final apply in page.apply) {
            await apply();
          }
          await _database.deleteStrayScatter();
          await _save(key, '${page.cursor}');
        });
      }
      cursor = page.cursor;
      hasMore = page.hasMore;
    }
  }

  void _stillFor(String account) {
    if (_account != account) throw const _AccountChanged();
  }

  Future<String?> _saved(String name) async {
    final query = _database.select(_database.syncState)
      ..where((s) => s.name.equals(name));
    return (await query.getSingleOrNull())?.value;
  }

  Future<void> _save(String name, String value) => _database
      .into(_database.syncState)
      .insertOnConflictUpdate(
        SyncStateCompanion.insert(name: name, value: value),
      );

  void _show(SyncStatus status) {
    if (status == _status) return;
    _status = status;
    _changes.add(status);
  }
}

class _AccountChanged implements Exception {
  const new();
}
