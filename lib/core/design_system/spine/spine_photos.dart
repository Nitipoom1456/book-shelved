import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:material_ui/material_ui.dart';

typedef LoadSpinePhoto = Future<ui.Image?> Function(String name);

class SpinePhotos extends ChangeNotifier {
  new(this._load);

  factory reading(Future<Uint8List?> Function(String name) read) =>
      SpinePhotos((name) async {
        final bytes = await read(name);
        return bytes == null ? null : await decode(bytes);
      });

  static Future<ui.Image?> decode(Uint8List bytes, {int? height}) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetHeight: height);
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } on Exception {
      return null;
    }
  }

  final LoadSpinePhoto _load;
  final Map<String, ui.Image?> _images = {};
  bool _disposed = false;

  ui.Image? imageOf(String name) {
    if (!_images.containsKey(name)) {
      _images[name] = null;
      unawaited(_fetch(name));
    }
    return _images[name];
  }

  Future<void> _fetch(String name) async {
    final image = await _load(name);
    if (image == null || _disposed) return;
    _images[name] = image;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class SpinePhotoScope extends InheritedNotifier<SpinePhotos> {
  const new({required SpinePhotos photos, required super.child, super.key})
    : super(notifier: photos);

  static ui.Image? of(BuildContext context, Book book) =>
      named(context, book.spinePhoto);

  static ui.Image? named(BuildContext context, String? photo) => photo == null
      ? null
      : context
            .dependOnInheritedWidgetOfExactType<SpinePhotoScope>()
            ?.notifier
            ?.imageOf(photo);
}
