import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/data/spine/dominant_color.dart';
import 'package:flutter/painting.dart';

typedef CoverImageResolver = ImageProvider? Function(Book book);

CoverImageResolver coverImagesFrom(CoverCache covers) =>
    (book) => switch ((book.coverPath, book.coverUrl)) {
      (final path?, _) => FileImage(File(path)),
      (_, final url?) => covers.imageOf(url),
      _ => null,
    };

ImageProvider? coverImageOf(Book book) {
  if (book.coverPath case final path?) return FileImage(File(path));
  if (book.coverUrl case final url?) return NetworkImage(url);
  return null;
}

class SpineColorService {
  new(this._books, {this._coverImage = coverImageOf, this.sampleSize = 48});

  final BookRepository _books;
  final CoverImageResolver _coverImage;
  final int sampleSize;
  final Map<String, Future<Book>> _pending = {};

  Future<Book> ensureSpineColor(Book book) async {
    if (book.spineColor != null) return book;
    if (_pending[book.id] case final inFlight?) return await inFlight;
    final extraction = _pending[book.id] = _extractAndSave(book);
    try {
      return await extraction;
    } finally {
      unawaited(_pending.remove(book.id));
    }
  }

  Future<Book> _extractAndSave(Book book) async {
    final cover = _coverImage(book);
    if (cover == null) return book;
    final color = await extractDominantColor(cover);
    if (color == null) return book;
    return await _books.setSpineColor(book.id, color);
  }

  Future<int?> extractDominantColor(ImageProvider cover) async {
    final pixels = await _samplePixels(cover);
    if (pixels == null) return null;
    return await Isolate.run(() => dominantColor(pixels));
  }

  Future<Uint8List?> _samplePixels(ImageProvider cover) async {
    final image = await _decode(
      ResizeImage(
        cover,
        width: sampleSize,
        height: sampleSize,
        policy: ResizeImagePolicy.fit,
      ),
    );
    if (image == null) return null;
    try {
      final data = await image.toByteData();
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<ui.Image?> _decode(ImageProvider provider) {
    final completer = Completer<ui.Image?>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void finish(ui.Image? image) {
      stream.removeListener(listener);
      if (completer.isCompleted) {
        image?.dispose();
      } else {
        completer.complete(image);
      }
    }

    listener = ImageStreamListener((info, _) {
      finish(info.image.clone());
      info.dispose();
    }, onError: (_, _) => finish(null));
    stream.addListener(listener);
    return completer.future;
  }
}
