import 'dart:io';

import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/covers/image_picker_cover_photo_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  late Directory temp;
  late Directory documents;
  late File photo;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('cover_store_test');
    documents = Directory('${temp.path}/documents')..createSync();
    photo = File('${temp.path}/IMG_0001.JPG')..writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() => temp.deleteSync(recursive: true));

  ImagePickerCoverPhotoStore store(PickImage pickImage) =>
      ImagePickerCoverPhotoStore(
        pickImage: pickImage,
        documents: () async => documents,
      );

  test(
    'copies the photo into the covers folder of the app documents',
    () async {
      final path = await store((_) async => XFile(photo.path))
          .pick(CoverPhotoSource.gallery);

      expect(path, isNotNull);
      final saved = File(path!);
      expect(saved.parent.path, '${documents.path}/covers');
      expect(saved.path, endsWith('.jpg'));
      expect(saved.readAsBytesSync(), [1, 2, 3]);
    },
  );

  test('gives every photo its own file name', () async {
    final picker = store((_) async => XFile(photo.path));

    final first = await picker.pick(CoverPhotoSource.camera);
    final second = await picker.pick(CoverPhotoSource.camera);

    expect(first, isNot(second));
  });

  group('clearing unused photos', () {
    test('keeps what a book uses, wherever the app folder was', () async {
      final photos = store((_) async => XFile(photo.path));
      final kept = (await photos.pick(CoverPhotoSource.camera))!;
      final unused = (await photos.pick(CoverPhotoSource.camera))!;
      final name = kept.split('/').last;

      await photos.clearUnused({'/an/older/app/folder/covers/$name'});

      expect(File(kept).existsSync(), isTrue);
      expect(File(unused).existsSync(), isFalse);
    });

    test('does nothing before the first photo', () async {
      await store((_) async => null).clearUnused({});

      expect(Directory('${documents.path}/covers').existsSync(), isFalse);
    });
  });

  test('asks the picker for the source it is given', () async {
    final asked = <ImageSource>[];
    final picker = store((source) async {
      asked.add(source);
      return null;
    });

    await picker.pick(CoverPhotoSource.camera);
    await picker.pick(CoverPhotoSource.gallery);

    expect(asked, [ImageSource.camera, ImageSource.gallery]);
  });

  test('returns null when the person cancels', () async {
    expect(
      await store((_) async => null).pick(CoverPhotoSource.camera),
      isNull,
    );
    expect(Directory('${documents.path}/covers').existsSync(), isFalse);
  });

  test('reports a denied camera as CoverPhotoAccessDenied', () async {
    final picker = store(
      (_) => throw PlatformException(code: 'camera_access_denied'),
    );

    await expectLater(
      picker.pick(CoverPhotoSource.camera),
      throwsA(
        isA<CoverPhotoAccessDenied>().having(
          (e) => e.source,
          'source',
          CoverPhotoSource.camera,
        ),
      ),
    );
  });

  test('reports a denied photo library as CoverPhotoAccessDenied', () async {
    final picker = store(
      (_) => throw PlatformException(code: 'photo_access_denied'),
    );

    await expectLater(
      picker.pick(CoverPhotoSource.gallery),
      throwsA(isA<CoverPhotoAccessDenied>()),
    );
  });

  test('lets other platform errors through', () async {
    final picker = store((_) => throw PlatformException(code: 'no_camera'));

    await expectLater(
      picker.pick(CoverPhotoSource.camera),
      throwsA(isA<PlatformException>()),
    );
  });
}
