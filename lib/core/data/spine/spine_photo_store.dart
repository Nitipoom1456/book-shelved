import 'dart:io';
import 'dart:typed_data';

import 'package:book_shelved/core/data/photos/photo_folder.dart';
import 'package:path_provider/path_provider.dart';

abstract interface class SpinePhotoStore {
  Future<String> save(Uint8List png);

  Future<Uint8List?> read(String name);
}

class FileSpinePhotoStore implements SpinePhotoStore {
  const new(this.folder);

  static Future<FileSpinePhotoStore> open({
    required Set<String> used,
    Directory? folder,
  }) async {
    final spines =
        folder ??
        Directory('${(await getApplicationDocumentsDirectory()).path}/spines');
    await spines.create(recursive: true);
    await for (final entry in spines.list()) {
      if (entry is File && !used.contains(entry.uri.pathSegments.last)) {
        await entry.delete();
      }
    }
    return FileSpinePhotoStore(PhotoFolder(spines));
  }

  final PhotoFolder folder;

  @override
  Future<String> save(Uint8List png) => folder.save(png, type: 'png');

  @override
  Future<Uint8List?> read(String name) => folder.read(name);
}
