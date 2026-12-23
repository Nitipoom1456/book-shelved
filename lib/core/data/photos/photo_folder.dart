import 'dart:io';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

class PhotoFolder {
  const new(this._folder);

  static const _uuid = Uuid();

  final Directory _folder;

  File _fileOf(String name) => File('${_folder.path}/$name');

  Future<String> save(Uint8List photo, {String type = 'jpg'}) async {
    final name = '${_uuid.v4()}.$type';
    await _folder.create(recursive: true);
    await _fileOf(name).writeAsBytes(photo, flush: true);
    return name;
  }

  Future<Uint8List?> read(String name) async {
    try {
      return await _fileOf(name).readAsBytes();
    } on FileSystemException {
      return null;
    }
  }
}
