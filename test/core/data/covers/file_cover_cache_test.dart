import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:book_shelved/core/data/covers/file_cover_cache.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQ'
  'GAhKmMIQAAAABJRU5ErkJggg==',
);
const _url = 'https://covers.example/a.jpg';
const _other = 'https://covers.example/b.jpg';

void main() {
  late Directory folder;
  late List<Uri> requests;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('covers');
    requests = [];
  });

  tearDown(() => folder.deleteSync(recursive: true));

  Future<FileCoverCache> open({int status = 200, bool offline = false}) =>
      FileCoverCache.open(
        MockClient((request) async {
          requests.add(request.url);
          if (offline) throw http.ClientException('offline', request.url);
          return http.Response.bytes(status == 200 ? _png : [], status);
        }),
        folder: folder,
      );

  test('names a cover by its address, the same every time', () {
    expect(FileCoverCache.nameOf(_url), FileCoverCache.nameOf(_url));
    expect(FileCoverCache.nameOf(_url), isNot(FileCoverCache.nameOf(_other)));
    expect(FileCoverCache.nameOf(_url), hasLength(16));
  });

  test('downloads a cover once and keeps it on disk', () async {
    final covers = await open();

    expect(covers.isKept(_url), isFalse);
    expect(await covers.bytesOf(_url), _png);
    expect(await covers.bytesOf(_url), _png);

    expect(covers.isKept(_url), isTrue);
    expect(requests, hasLength(1));
    expect(
      File('${folder.path}/${FileCoverCache.nameOf(_url)}').existsSync(),
      isTrue,
    );
  });

  test('a kept cover loads offline after a restart', () async {
    await (await open()).bytesOf(_url);
    requests.clear();

    final restarted = await open(offline: true);

    expect(restarted.isKept(_url), isTrue);
    expect(await restarted.bytesOf(_url), _png);
    expect(requests, isEmpty);
  });

  test('asks the network once for covers wanted at the same time', () async {
    final covers = await open();

    await Future.wait([covers.bytesOf(_url), covers.bytesOf(_url)]);

    expect(requests, hasLength(1));
  });

  test('keeps nothing when the download fails', () async {
    final missing = await open(status: 404);
    expect(await missing.bytesOf(_url), isNull);
    expect(missing.isKept(_url), isFalse);

    final offline = await open(offline: true);
    expect(await offline.bytesOf(_url), isNull);
    expect(offline.isKept(_url), isFalse);
    expect(folder.listSync(), isEmpty);
  });

  test('downloads again when a kept file has gone', () async {
    final covers = await open();
    await covers.bytesOf(_url);
    File('${folder.path}/${FileCoverCache.nameOf(_url)}').deleteSync();

    expect(await covers.bytesOf(_url), _png);
    expect(requests, hasLength(2));
  });

  test('keepOnly downloads missing covers and deletes the rest', () async {
    final covers = await open();
    await covers.bytesOf(_other);
    await covers.keepOnly({_url});

    expect(covers.isKept(_url), isTrue);
    expect(covers.isKept(_other), isFalse);
    expect(folder.listSync().map((entry) => entry.uri.pathSegments.last), [
      FileCoverCache.nameOf(_url),
    ]);
  });

  test('a left-over partial download is cleared on open', () async {
    File('${folder.path}/left-over.part').writeAsBytesSync([1]);

    await open();

    expect(folder.listSync(), isEmpty);
  });

  test('keepOnly shares a download already in progress', () async {
    final answer = Completer<http.Response>();
    final covers = await FileCoverCache.open(
      MockClient((request) {
        requests.add(request.url);
        return answer.future;
      }),
      folder: folder,
    );

    final shown = covers.bytesOf(_url);
    await pumpEventQueue();
    final keeping = covers.keepOnly({_url});
    await pumpEventQueue();
    answer.complete(http.Response.bytes(_png, 200));

    expect(await shown, _png);
    await keeping;
    expect(covers.isKept(_url), isTrue);
    expect(requests, hasLength(1));
  });

  testWidgets('serves a kept cover as an image', (tester) async {
    final covers = (await tester.runAsync(open))!;

    final image = await tester.runAsync(() async {
      final provider = covers.imageOf(_url);
      final stream = provider.resolve(ImageConfiguration.empty);
      final info = await _first(stream);
      return info.image;
    });

    expect(image!.width, 1);
    expect(covers.imageOf(_url), covers.imageOf(_url));
    expect(covers.imageOf(_url), isNot(covers.imageOf(_other)));
  });
}

Future<ImageInfo> _first(ImageStream stream) {
  final done = Completer<ImageInfo>();
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      done.complete(info);
    },
    onError: (error, _) {
      stream.removeListener(listener);
      done.completeError(error);
    },
  );
  stream.addListener(listener);
  return done.future;
}
