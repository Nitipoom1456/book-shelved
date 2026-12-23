import 'dart:io';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

class PhotoFolder {
  const new(this._folder);

  static const _uuid = Uuid();

  final Directory _folder;

  File _fileOf(String name) => File('${_folder.path}/$name');

  Future<String> save(Uint8List photo, {String type = 'jpg'}) async {
    final name = newName(type);
    await write(name, photo);
    return name;
  }

  static String newName(String type) => '${_uuid.v4()}.$type';

  Future<void> write(String name, Uint8List photo) async {
    await _folder.create(recursive: true);
    await _fileOf(name).writeAsBytes(photo, flush: true);
  }

  Future<void> keepOnly(Set<String> names) async {
    if (!_folder.existsSync()) return;
    await for (final entry in _folder.list()) {
      if (entry is File && !names.contains(entry.uri.pathSegments.last)) {
        await entry.delete();
      }
    }
  }

  Future<Uint8List?> read(String name) async {
    try {
      return await _fileOf(name).readAsBytes();
    } on FileSystemException {
      return null;
    }
  }
}
