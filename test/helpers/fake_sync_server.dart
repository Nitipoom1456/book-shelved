import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/photos/photo_folder.dart';
import 'package:book_shelved/core/sync/api_sync_service.dart';
import 'package:book_shelved/core/sync/photo_sync.dart';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

typedef Row = Map<String, Object?>;

class FakeSyncServer {
  static const _prefix = '/v1/sync/';

  final _rows = <String, Map<String, ({int version, Row row})>>{};
  final calls = <String>[];
  int _version = 0;
  int _purgedBefore = 0;
  bool paid = true;
  bool bought = false;
  int? checkFails;
  bool hasStorage = true;
  bool refusesPhotos = false;
  final photos = <String, Uint8List>{};
  final _announced = <String, ({String type, int size})>{};
  bool Function(String table, Row row) refuses = (_, _) => false;

  List<Row> rows(String table) => [
    for (final stored in (_rows[table] ?? {}).values) stored.row,
  ];

  Row row(String table, String id) => _rows[table]![id]!.row;

  void purge() {
    for (final rows in _rows.values) {
      rows.removeWhere((_, stored) {
        final deleted = stored.row['deletedAt'] != null;
        if (deleted) _purgedBefore = max(_purgedBefore, stored.version);
        return deleted;
      });
    }
  }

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
        'coverPhotoKey',
        'spineFinish',
      ])
        empty: null,
      for (final list in ['authors', 'categories', 'pastReads'])
        list: <Object?>[],
    },
  ]);

  ({int status, Object? body}) handle(String method, Uri uri, String sent) {
    calls.add('$method ${uri.path}');
    if (uri.path == ApiSyncService.entitlementCheck) {
      if (checkFails case final status?) {
        return (status: status, body: _problem(status, 'about:blank'));
      }
      return (status: 200, body: {'lifetime': paid = bought});
    }
    if (!paid) {
      return (status: 403, body: _problem(403, 'entitlements/required'));
    }
    if (uri.path == PhotoSync.path) {
      return _photoLink(method, uri.queryParameters['key'], sent);
    }
    final table = uri.path.substring(_prefix.length);
    return method == 'GET'
        ? _pull(table, uri.queryParameters)
        : _push(table, (jsonDecode(sent) as List<Object?>).cast<Row>());
  }

  ({int status, Object? body}) _photoLink(
    String method,
    String? asked,
    String sent,
  ) {
    if (!hasStorage) return (status: 503, body: {'type': 'about:blank'});
    final key = asked ?? 'reader/${_announced.length}.jpg';
    if (method == 'POST') {
      final photo = jsonDecode(sent) as Row;
      _announced[key] = (
        type: photo['contentType']! as String,
        size: photo['size']! as int,
      );
    }
    return (
      status: 200,
      body: {
        'key': key,
        'url': 'https://storage.test/$key',
        'expiresAt': '2026-12-23T09:05:00.000Z',
      },
    );
  }

  late final http.Client storage = MockClient((request) async {
    final key = request.url.path.substring(1);
    calls.add('${request.method} $key');
    if (request.headers.containsKey('authorization')) {
      return http.Response('', 400);
    }
    if (request.method == 'GET') {
      final photo = photos[key];
      return photo == null
          ? http.Response('', 404)
          : http.Response.bytes(photo, 200);
    }
    final announced = _announced[key];
    if (refusesPhotos ||
        announced?.type != request.headers['content-type'] ||
        announced?.size != request.bodyBytes.length) {
      return http.Response('', 403);
    }
    photos[key] = request.bodyBytes;
    return http.Response('', 200);
  });

  PhotoSync photoSync(AppDatabase database, ApiClient api, {String? folder}) =>
      PhotoSync(
        database: database,
        api: api,
        storage: storage,
        covers: PhotoFolder(Directory('$folder/covers')),
        spines: PhotoFolder(Directory('$folder/spines')),
      );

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

  static Row _problem(int status, String type) => {
    'type': type,
    'title': '',
    'status': status,
    'detail': null,
    'requestId': '',
  };

  ({int status, Object? body}) _pull(String table, Map<String, String> query) {
    final cursor = int.parse(query['cursor']!);
    final limit = int.parse(query['limit']!);
    if (cursor > 0 && cursor < _purgedBefore && query['full'] != 'true') {
      return (status: 410, body: _problem(410, 'sync/cursor-expired'));
    }
    final newer = [
      for (final stored in (_rows[table] ?? {}).values)
        if (stored.version > cursor) stored,
    ]..sort((a, b) => a.version.compareTo(b.version));
    final page = newer.take(limit).toList();
    return (
      status: 200,
      body: {
        'items': [for (final stored in page) stored.row],
        'nextCursor': newer.length > page.length
            ? page.last.version
            : [
                cursor,
                _purgedBefore,
                for (final rows in _rows.values)
                  for (final stored in rows.values) stored.version,
              ].reduce(max),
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
