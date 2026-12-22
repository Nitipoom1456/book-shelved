import 'dart:io';
import 'dart:typed_data';

import 'package:book_shelved/core/data/spine/spine_photo_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('spines'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<FileSpinePhotoStore> open(Set<String> used) =>
      FileSpinePhotoStore.open(used: used, folder: folder);

  test('gives back a file name that still reads after a restart', () async {
    final png = Uint8List.fromList([1, 2, 3]);
    final name = await (await open({})).save(png);

    expect(name, isNot(contains('/')));
    expect(await (await open({name})).read(name), png);
  });

  test('a photo that is gone reads as nothing', () async {
    expect(await (await open({})).read('gone.png'), isNull);
  });

  test('opening clears the photos no book uses', () async {
    final store = await open({});
    final kept = await store.save(Uint8List.fromList([1]));
    final retaken = await store.save(Uint8List.fromList([2]));

    final reopened = await open({kept});

    expect(await reopened.read(kept), isNotNull);
    expect(await reopened.read(retaken), isNull);
  });
}
