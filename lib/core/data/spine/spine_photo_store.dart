import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

abstract interface class SpinePhotoStore {
  Future<String> save(Uint8List png);

  Future<Uint8List?> read(String name);
}

class FileSpinePhotoStore implements SpinePhotoStore {
  const new(this._folder);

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
    return FileSpinePhotoStore(spines);
  }

  static const _uuid = Uuid();

  final Directory _folder;

  File _fileOf(String name) => File('${_folder.path}/$name');

  @override
  Future<String> save(Uint8List png) async {
    final name = '${_uuid.v4()}.png';
    await _fileOf(name).writeAsBytes(png, flush: true);
    return name;
  }

  @override
  Future<Uint8List?> read(String name) async {
    try {
      return await _fileOf(name).readAsBytes();
    } on FileSystemException {
      return null;
    }
  }
}
