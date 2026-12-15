import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class FileCoverCache implements CoverCache {
  new _(this._folder, this._client, this._kept);

  static Future<FileCoverCache> open(
    http.Client client, {
    Directory? folder,
  }) async {
    final covers =
        folder ??
        Directory('${(await getApplicationSupportDirectory()).path}/covers');
    await covers.create(recursive: true);
    final kept = <String>{};
    await for (final entry in covers.list()) {
      if (entry is! File) continue;
      if (entry.path.endsWith(_partial)) {
        await _delete(entry);
      } else {
        kept.add(entry.uri.pathSegments.last);
      }
    }
    return FileCoverCache._(covers, client, kept);
  }

  static const _partial = '.part';
  static const timeout = Duration(seconds: 20);

  final Directory _folder;
  final http.Client _client;
  final Set<String> _kept;
  final Map<String, Future<Uint8List?>> _downloads = {};

  static String nameOf(String url) {
    final bytes = utf8.encode(url);
    String fnv(int seed) {
      var hash = seed;
      for (final byte in bytes) {
        hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
      }
      return hash.toRadixString(16).padLeft(8, '0');
    }

    return '${fnv(0x811c9dc5)}${fnv(0x050c5d1f)}';
  }

  File _fileOf(String name) => File('${_folder.path}/$name');

  @override
  ImageProvider imageOf(String url) => _KeptCover(url, this);

  @override
  bool isKept(String url) => _kept.contains(nameOf(url));

  @override
  Future<void> keepOnly(Set<String> urls) async {
    final wanted = {for (final url in urls) nameOf(url)};
    await for (final entry in _folder.list()) {
      final name = entry.uri.pathSegments.last;
      if (entry is! File || wanted.contains(name)) continue;
      if (name.endsWith(_partial)) continue;
      _kept.remove(name);
      await _delete(entry);
    }
    for (final url in urls) {
      if (!isKept(url)) await _download(url);
    }
  }

  Future<Uint8List?> bytesOf(String url) async {
    final name = nameOf(url);
    if (_kept.contains(name)) {
      try {
        return await _fileOf(name).readAsBytes();
      } on FileSystemException {
        _kept.remove(name);
      }
    }
    return await _download(url);
  }

  Future<Uint8List?> _download(String url) =>
      _downloads[url] ??= _fetch(url).whenComplete(() {
        unawaited(_downloads.remove(url));
      });

  Future<Uint8List?> _fetch(String url) async {
    final http.Response response;
    try {
      response = await _client.get(Uri.parse(url)).timeout(timeout);
    } on Exception {
      return null;
    }
    final bytes = response.bodyBytes;
    if (response.statusCode != HttpStatus.ok || bytes.isEmpty) return null;
    final name = nameOf(url);
    final partial = _fileOf('$name$_partial');
    try {
      await partial.writeAsBytes(bytes, flush: true);
      await partial.rename(_fileOf(name).path);
      _kept.add(name);
    } on FileSystemException {
      await _delete(partial);
    }
    return bytes;
  }

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      return;
    }
  }
}

@immutable
class _KeptCover extends ImageProvider<_KeptCover> {
  const new(this.url, this.cache);

  final String url;
  final FileCoverCache cache;

  @override
  Future<_KeptCover> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_KeptCover key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _codec(decode),
        scale: 1,
        debugLabel: url,
      );

  Future<ui.Codec> _codec(ImageDecoderCallback decode) async {
    final bytes = await cache.bytesOf(url);
    if (bytes == null) throw StateError('No cover at $url');
    return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) =>
      other is _KeptCover && other.url == url && identical(other.cache, cache);

  @override
  int get hashCode => Object.hash(url, cache);
}
