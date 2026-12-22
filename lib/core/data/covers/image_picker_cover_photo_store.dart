import 'dart:io';

import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

typedef PickImage = Future<XFile?> Function(ImageSource source);

class ImagePickerCoverPhotoStore implements CoverPhotoStore {
  new({PickImage? pickImage, Future<Directory> Function()? documents})
    : _pickImage = pickImage ?? _pickWithImagePicker,
      _documents = documents ?? getApplicationDocumentsDirectory;

  static const folder = 'covers';
  static const maxSide = 1200.0;
  static const quality = 85;
  static const _deniedCodes = {'camera_access_denied', 'photo_access_denied'};
  static const _uuid = Uuid();

  final PickImage _pickImage;
  final Future<Directory> Function() _documents;

  static Future<XFile?> _pickWithImagePicker(ImageSource source) =>
      ImagePicker().pickImage(
        source: source,
        maxWidth: maxSide,
        maxHeight: maxSide,
        imageQuality: quality,
      );

  Future<Directory> _covers() async =>
      Directory('${(await _documents()).path}/$folder');

  Future<void> clearUnused(Set<String> usedPaths) async {
    final used = {
      for (final path in usedPaths) File(path).uri.pathSegments.last,
    };
    try {
      final covers = await _covers();
      if (!covers.existsSync()) return;
      await for (final entry in covers.list()) {
        if (entry is File && !used.contains(entry.uri.pathSegments.last)) {
          await entry.delete();
        }
      }
    } on FileSystemException {
      return;
    }
  }

  @override
  Future<String?> pick(CoverPhotoSource source) async {
    final XFile? photo;
    try {
      photo = await _pickImage(switch (source) {
        CoverPhotoSource.camera => ImageSource.camera,
        CoverPhotoSource.gallery => ImageSource.gallery,
      });
    } on PlatformException catch (e) {
      if (_deniedCodes.contains(e.code)) throw CoverPhotoAccessDenied(source);
      rethrow;
    }
    if (photo == null) return null;
    final covers = await _covers();
    await covers.create(recursive: true);
    final extension = photo.name.contains('.')
        ? photo.name.substring(photo.name.lastIndexOf('.')).toLowerCase()
        : '.jpg';
    final target = '${covers.path}/${_uuid.v4()}$extension';
    await photo.saveTo(target);
    return target;
  }
}
