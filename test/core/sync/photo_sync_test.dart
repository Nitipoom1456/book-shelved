import 'dart:io';
import 'dart:typed_data';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/photos/photo_folder.dart';
import 'package:book_shelved/core/sync/photo_sync.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../helpers/fake_sync_server.dart';
import '../../helpers/sync_device.dart';

void main() {
  late FakeSyncServer server;
  late DateTime clock;
  late Device a;
  late Device b;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    server = FakeSyncServer();
    clock = DateTime.utc(2026, 12, 23, 9);
    a = Device(server, () => clock);
    b = Device(server, () => clock);
  });

  tearDown(() async {
    await a.close();
    await b.close();
  });

  void later() => clock = clock.add(const Duration(minutes: 1));

  PhotoFolder spinesOf(Device device) =>
      PhotoFolder(Directory('${device.folder.path}/spines'));

  Future<String> photograph(Device device, String kind, {int red = 200}) {
    final photo = img.Image(width: 40, height: 60)
      ..clear(img.ColorRgb8(red, 80, 40));
    return PhotoFolder(Directory('${device.folder.path}/$kind'))
        .save(img.encodePng(photo), type: 'png');
  }

  Future<Book> bookWithSpine(Device device, {String title = 'Dune'}) async =>
      await device.books.addBook(
        NewBook(title: title, spinePhoto: await photograph(device, 'spines')),
      );

  Future<int?> redOf(Device device, String bookId) async {
    final book = await device.books.getBook(bookId);
    final name = book?.spinePhoto;
    if (name == null) return null;
    final photo = img.decodeImage((await spinesOf(device).read(name))!)!;
    return photo.getPixel(20, 30).r.toInt();
  }

  List<String> uploads() => [
    for (final call in server.calls)
      if (call.startsWith('PUT ')) call,
  ];

  test('cover and spine photos reach the other device', () async {
    final added = await a.books.addBook(
      NewBook(
        title: 'Dune',
        coverPath: await photograph(a, 'covers'),
        spinePhoto: await photograph(a, 'spines'),
      ),
    );

    expect(await a.run(), SyncStatus.synced);
    expect(await b.run(), SyncStatus.synced);

    final book = (await b.books.getBook(added.id))!;
    expect(File(book.coverPath!).readAsBytesSync(), isNotEmpty);
    expect(await redOf(b, added.id), closeTo(200, 12));
    expect(server.photos, hasLength(2));

    await a.run();
    await b.run();
    expect(uploads(), hasLength(2));
    expect(await a.unsent(), 0);
  });

  test('a new photo replaces the old one, and removing it travels', () async {
    final book = await bookWithSpine(a);
    await a.run();
    await b.run();

    later();
    await a.books.setSpinePhoto(
      book.id,
      await photograph(a, 'spines', red: 20),
    );
    await a.run();
    await b.run();
    expect(await redOf(b, book.id), closeTo(20, 12));

    later();
    await b.books.setSpinePhoto(book.id, null);
    await b.run();
    await a.run();
    expect((await a.books.getBook(book.id))!.spinePhoto, isNull);
    expect(server.row('books', book.id)['spinePhotoKey'], isNull);
  });

  test('a photo taken before sync could send it still goes up', () async {
    server.hasStorage = false;
    final book = await bookWithSpine(a);
    expect(await a.run(), SyncStatus.synced);
    await b.run();
    later();
    await b.books.rate(book.id, 5);
    await b.run();

    server.hasStorage = true;
    await a.run();
    await b.run();

    expect((await a.books.getBook(book.id))!.rating, 5);
    expect((await b.books.getBook(book.id))!.rating, 5);
    expect(await redOf(b, book.id), closeTo(200, 12));
  });

  test('a photo retaken during the upload does not get the old key', () async {
    final book = await bookWithSpine(a);
    var retaken = false;
    a.connection.before = (call) async {
      if (retaken || call != 'POST ${PhotoSync.path}') return;
      retaken = true;
      later();
      await a.books.setSpinePhoto(
        book.id,
        await photograph(a, 'spines', red: 20),
      );
    };
    await a.run();
    await a.run();
    await b.run();

    expect(await redOf(b, book.id), closeTo(20, 12));
  });

  test('another account gets its own copies', () async {
    final book = await bookWithSpine(a);
    await a.run();
    final before = server.row('books', book.id)['spinePhotoKey'];

    final other = FakeSyncServer();
    final sync = a.signedInTo(other);
    addTearDown(sync.close);
    await sync.syncNow();

    expect(before, isNotNull);
    expect(other.photos, hasLength(1));
    expect(await redOf(a, book.id), isNotNull);
  });

  test('photos of books put aside stay here until they return', () async {
    final mine = await bookWithSpine(b);
    await a.books.addBook(const NewBook(title: 'Account'));
    await a.run();
    await b.run();
    await b.sync.answer(merge: false);
    expect(server.photos, isEmpty);

    await b.sync.bringBack();
    await b.run();
    expect(server.photos, hasLength(1));
    expect(await redOf(b, mine.id), isNotNull);
  });

  test('brought back into another account, photos go up again', () async {
    final mine = await bookWithSpine(a);
    await a.run();
    final other = FakeSyncServer()..holdBook('Other');
    final sync = a.signedInTo(other);
    addTearDown(sync.close);
    await sync.syncNow();
    await sync.answer(merge: false);
    expect(other.photos, isEmpty);

    await sync.bringBack();
    await sync.syncNow();
    expect(other.photos, hasLength(1));
    expect(await redOf(a, mine.id), isNotNull);
  });

  test('an edit from a phone that never saw the cover keeps it', () async {
    server.hasStorage = false;
    final book = await a.books.addBook(
      NewBook(title: 'Dune', coverPath: await photograph(a, 'covers')),
    );
    await a.run();
    await b.run();
    later();
    await b.books.rate(book.id, 5);
    server.hasStorage = true;
    await a.run();
    await b.run();

    await a.run();
    await b.run();
    expect((await a.books.getBook(book.id))!.coverPath, isNotNull);
    expect((await b.books.getBook(book.id))!.coverPath, isNotNull);
    expect((await a.books.getBook(book.id))!.rating, 5);
  });

  test('photos nobody can use are skipped, the others still go', () async {
    final broken = await spinesOf(a).save(Uint8List.fromList([1, 2, 3]));
    await a.books.addBook(NewBook(title: 'Broken', spinePhoto: broken));
    await a.books.addBook(
      const NewBook(title: 'Missing', spinePhoto: 'gone.png'),
    );
    final good = await bookWithSpine(a);

    expect(await a.run(), SyncStatus.synced);
    expect(server.photos, hasLength(1));

    server.photos.clear();
    expect(await b.run(), SyncStatus.synced);
    expect((await b.books.getBook(good.id))!.spinePhoto, isNull);
  });

  test('a refused upload is a failure and leaves the books synced', () async {
    final book = await bookWithSpine(a);
    server.refusesPhotos = true;

    expect(await a.run(), SyncStatus.failed);
    expect(server.row('books', book.id)['title'], 'Dune');

    server.refusesPhotos = false;
    expect(await a.run(), SyncStatus.synced);
    expect(server.photos, hasLength(1));
  });
}
