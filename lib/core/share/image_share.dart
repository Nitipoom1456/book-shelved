import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

abstract base class ImageShare {
  Future<void> shareImage(Uint8List png, {required String name, Rect? origin});
}

final class SystemImageShare extends ImageShare {
  @override
  Future<void> shareImage(
    Uint8List png, {
    required String name,
    Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png', name: name)],
        fileNameOverrides: [name],
        sharePositionOrigin: origin,
      ),
    );
  }
}
