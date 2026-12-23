import 'dart:async';
import 'dart:math';

import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/api/generated/exports.dart'
    show Entitlements, PushResult;
import 'package:book_shelved/core/auth/auth_repository.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/pile_queries.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/sync/photo_sync.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/core/sync/sync_tables.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';

typedef _Page = ({
  List<String> ids,
  List<Future<void> Function()> apply,
  bool anyLive,
  int cursor,
  bool hasMore,
});

class ApiSyncService implements SyncService {
  new({
    required this._database,
    required this._api,
    required this._auth,
    required this._entitlements,
    required this._photos,
  }) : _tables = SyncTable.of(_database);

  static const settle = Duration(seconds: 3);
  static const firstRetry = Duration(seconds: 30);
  static const longestRetry = Duration(minutes: 5);
  static const pushSize = 200;
  static const pullSize = 500;
  static const mostRefused = 10;
  static const entitlementCheck = '/v1/me/entitlements/refresh';
  static const _accountKey = 'account';

  final AppDatabase _database;
  final ApiClient _api;
  final AuthRepository _auth;
  final EntitlementService _entitlements;
  final PhotoSync _photos;
  final List<SyncTable> _tables;
  final _refused = <(String, String), int>{};
  final _changes = StreamController<SyncStatus>.broadcast();
  final _moves = StreamController<MoveIn?>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  AppLifecycleListener? _lifecycle;
  Timer? _settling;
  Timer? _retry;
  int _failures = 0;
  Future<void>? _running;
  bool _again = false;
  String? _syncedFor;
  SyncStatus _status = SyncStatus.off;
  MoveIn? _moveIn;
  bool? _merge;

  SyncTable get _books => _tables.firstWhere((table) => table is BooksSync);

  String? get _account => _entitlements.canSync ? _auth.user?.id : null;

  @override
  SyncStatus get status => _status;

  @override
  Stream<SyncStatus> watchStatus() =>
      watchValue(() => _status, _changes.stream);

  @override
  MoveIn? get moveIn => _moveIn;

  @override
  Stream<MoveIn?> watchMoveIn() => watchValue(() => _moveIn, _moves.stream);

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
              _database.goals,
            ]),
          )
          .listen((_) => _edited()),
    ]);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_status != SyncStatus.waiting) _sync().ignore();
      },
    );
  }

  Future<void> close() async {
    _lifecycle?.dispose();
    _settling?.cancel();
    _retry?.cancel();
    await Future.wait([for (final one in _subscriptions) one.cancel()]);
    await _running;
    _retry?.cancel();
    await _changes.close();
    await _moves.close();
  }

  @override
  Future<void> syncNow() {
    _refused.clear();
    return _sync();
  }

  @override
  Future<void> answer({required bool merge}) {
    if (_status != SyncStatus.waiting) return Future.value();
    _merge = merge;
    return _sync();
  }

  @override
  Stream<int> watchAside() {
    final count = _database.books.id.count();
    final query = _database.selectOnly(_database.books)
      ..addColumns([count])
      ..where(_database.isAsideBook);
    return query.map((row) => row.read(count)!).watchSingle();
  }

  @override
  Future<void> bringBack() => _database.transaction(() async {
    await _photos.forgetKeys(aside: true);
    await _database
        .update(_database.piles)
        .write(const PilesCompanion(aside: Value(false)));
    await _database
        .update(_database.books)
        .write(const BooksCompanion(aside: Value(false)));
    await _database
        .update(_database.goals)
        .write(const GoalsCompanion(aside: Value(false)));
    for (final table in _tables) {
      await table.markAllUnsent();
    }
  });

  void _accessChanged() {
    final account = _account;
    if (account == _syncedFor) return;
    _syncedFor = account;
    _merge = null;
    _showMoveIn(null);
    if (account == null) _retry?.cancel();
    _sync().ignore();
  }

  void _edited() {
    if (_account == null) return;
    _settling?.cancel();
    _settling = Timer(settle, () async {
      if (_status == SyncStatus.waiting) return;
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
      try {
        return await _syncAll(account);
      } on ApiProblem catch (problem) {
        if (problem.type != ApiProblem.paidOnly || !await _serverSeesPaid()) {
          rethrow;
        }
        return await _syncAll(account);
      }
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

  Future<SyncStatus> _syncAll(String account) async {
    if (!await _belongTo(account)) return SyncStatus.waiting;
    for (final table in _tables) {
      await _push(table, account);
      await _pull(table, account);
    }
    await _movePhotos(account);
    return _refused.isEmpty ? SyncStatus.synced : SyncStatus.failed;
  }

  Future<bool> _serverSeesPaid() async {
    final seen = await _api.post(
      entitlementCheck,
      const <String, Object?>{},
      read: Entitlements.fromJson,
    );
    return seen.lifetime;
  }

  Future<bool> _belongTo(String account) async {
    if (await _saved(_accountKey) == account) return true;
    final hasBooks = (await _database.liveBooks().get()).isNotEmpty;
    if (hasBooks && _merge == null && await _hasBooksOnline(account)) {
      return false;
    }
    final merge = _merge ?? true;
    await _database.transaction(() async {
      _stillFor(account);
      await _database.delete(_database.syncState).go();
      for (final table in _tables) {
        await table.markAllUnsent();
        if (!merge) await table.setAside();
      }
      await _photos.forgetKeys(aside: false);
      if (!merge) await _database.deleteStrayScatter();
      await _save(_accountKey, account);
    });
    _merge = null;
    if (hasBooks && merge) {
      var total = 0;
      for (final table in _tables) {
        total += (await table.unsent()).length;
      }
      _stillFor(account);
      _showMoveIn((sent: 0, total: total));
    }
    return true;
  }

  Future<bool> _hasBooksOnline(String account) async {
    var cursor = 0;
    while (true) {
      _stillFor(account);
      final page = await _fetch(_books, cursor, full: true);
      if (page.anyLive) return true;
      if (!page.hasMore) return false;
      cursor = page.cursor;
    }
  }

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
    if (_moveIn case final move?) {
      _showMoveIn((
        sent: min(move.sent + rows.length, move.total),
        total: move.total,
      ));
    }
  }

  Future<void> _pull(
    SyncTable table,
    String account, {
    bool startingOver = false,
  }) async {
    final key = 'cursor/${table.name}';
    var cursor = startingOver ? 0 : int.parse(await _saved(key) ?? '0');
    final full = cursor == 0;
    final received = <String>{};
    var hasMore = true;
    while (hasMore) {
      _stillFor(account);
      final _Page page;
      try {
        page = await _fetch(table, cursor, full: full);
      } on ApiProblem catch (problem) {
        if (full || problem.type != ApiProblem.cursorExpired) rethrow;
        return await _pull(table, account, startingOver: true);
      }
      received.addAll(page.ids);
      if (page.cursor != cursor) {
        await _database.transaction(() async {
          _stillFor(account);
          for (final apply in page.apply) {
            await apply();
          }
          if (startingOver && !page.hasMore) {
            await table.dropSentExcept(received);
          }
          await _database.deleteStrayScatter();
          if (!startingOver || !page.hasMore) {
            await _save(key, '${page.cursor}');
          }
        });
      }
      cursor = page.cursor;
      hasMore = page.hasMore;
    }
  }

  Future<void> _movePhotos(String account) async {
    void stillAllowed() => _stillFor(account);
    bool pausing() => _again;
    try {
      if (await _photos.upload(stillAllowed: stillAllowed, pausing: pausing)) {
        await _push(_books, account);
      }
      await _photos.download(stillAllowed: stillAllowed, pausing: pausing);
    } on ApiProblem catch (problem) {
      if (problem.status != 503) rethrow;
    }
  }

  Future<_Page> _fetch(SyncTable table, int cursor, {required bool full}) =>
      _api.get<_Page>(
        '/v1/sync/${table.name}?cursor=$cursor&limit=$pullSize&full=$full',
        read: (json) {
          final items = (json['items']! as List<Object?>)
              .cast<Map<String, Object?>>();
          return (
            ids: [for (final item in items) item['id']! as String],
            apply: [for (final item in items) table.read(item)],
            anyLive: items.any((item) => item['deletedAt'] == null),
            cursor: json['nextCursor']! as int,
            hasMore: json['hasMore']! as bool,
          );
        },
      );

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

  void _showMoveIn(MoveIn? moveIn) {
    if (moveIn == _moveIn) return;
    _moveIn = moveIn;
    _moves.add(moveIn);
  }
}

class _AccountChanged implements Exception {
  const new();
}
