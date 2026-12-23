import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef Row = Map<String, Object?>;

class FakeSyncServer {
  static const _prefix = '/v1/sync/';

  final _rows = <String, Map<String, ({int version, Row row})>>{};
  final calls = <String>[];
  int _version = 0;
  bool paid = true;
  bool Function(String table, Row row) refuses = (_, _) => false;

  List<Row> rows(String table) => [
    for (final stored in (_rows[table] ?? {}).values) stored.row,
  ];

  Row row(String table, String id) => _rows[table]![id]!.row;

  void holdBook(String title) => _push('books', [
    {
      'id': title,
      'updatedAt': '2026-01-01T00:00:00.000Z',
      'addedAt': '2026-01-01T00:00:00.000Z',
      'pileId': 'main',
      'title': title,
      'status': 'dong',
      for (final empty in const [
        'deletedAt',
        'isbn',
        'googleBooksId',
        'pageCount',
        'coverUrl',
        'pricePaid',
        'purchasedAt',
        'startedAt',
        'finishedAt',
        'rating',
        'note',
        'sortOrder',
        'heightMm',
        'widthMm',
        'thicknessMm',
        'sizeClass',
        'spineColor',
        'spinePhotoKey',
      ])
        empty: null,
      for (final list in ['authors', 'categories', 'pastReads'])
        list: <Object?>[],
    },
  ]);

  ({int status, Object? body}) handle(String method, Uri uri, String sent) {
    calls.add('$method ${uri.path}');
    if (!paid) return (status: 403, body: {'type': 'entitlements/required'});
    final table = uri.path.substring(_prefix.length);
    return method == 'GET'
        ? _pull(table, uri.queryParameters)
        : _push(table, (jsonDecode(sent) as List<Object?>).cast<Row>());
  }

  ({int status, Object? body}) _push(String table, List<Row> pushed) {
    if (pushed.length > 500 || pushed.any((row) => refuses(table, row))) {
      return (status: 400, body: {'type': 'about:blank'});
    }
    final stored = _rows.putIfAbsent(table, () => {});
    for (final row in pushed) {
      final id = row['id']! as String;
      if (_wins(table, row, over: stored[id]?.row)) {
        stored[id] = (version: ++_version, row: row);
      }
    }
    return (status: 200, body: {'serverVersion': _version});
  }

  bool _wins(String table, Row row, {required Row? over}) {
    if (over == null) return true;
    return switch (table) {
      'status-events' => false,
      'explore-swipes' => over['deletedAt'] == null && row['deletedAt'] != null,
      _ => DateTime.parse(
        row['updatedAt']! as String,
      ).isAfter(DateTime.parse(over['updatedAt']! as String)),
    };
  }

  ({int status, Object? body}) _pull(String table, Map<String, String> query) {
    final cursor = int.parse(query['cursor']!);
    final limit = int.parse(query['limit']!);
    final newer = [
      for (final stored in (_rows[table] ?? {}).values)
        if (stored.version > cursor) stored,
    ]..sort((a, b) => a.version.compareTo(b.version));
    final page = newer.take(limit).toList();
    return (
      status: 200,
      body: {
        'items': [for (final stored in page) stored.row],
        'nextCursor': page.lastOrNull?.version ?? cursor,
        'hasMore': newer.length > page.length,
      },
    );
  }
}

class SyncConnection implements HttpClientAdapter {
  new(this._server);

  final FakeSyncServer _server;
  bool online = true;
  FutureOr<void> Function(String call)? before;
  bool Function(String call) losesAnswerTo = (_) => false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final call = '${options.method} ${options.uri.path}';
    final sent = requestStream == null
        ? ''
        : await utf8.decodeStream(requestStream);
    await before?.call(call);
    if (!online) throw const SocketException('offline');
    final answer = _server.handle(options.method, options.uri, sent);
    if (losesAnswerTo(call)) throw const SocketException('lost');
    return ResponseBody.fromString(
      jsonEncode(answer.body),
      answer.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
