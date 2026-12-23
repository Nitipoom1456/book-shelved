import 'dart:typed_data';

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/photo_background.dart';
import 'package:book_shelved/core/design_system/themes/readable_background.dart';
import 'package:book_shelved/core/entitlement/theme_kind.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:flutter/painting.dart';

final class CustomThemeBuilder {
  new(this._readPhoto);

  static const photoLeastVeil = 0.3;

  final Future<Uint8List?> Function(String file) _readPhoto;

  (CustomTheme, AppTheme)? _built;
  (String, BackgroundPainter)? _photo;

  AppTheme build(CustomTheme theme) {
    if (_built case (final known, final built) when known == theme) {
      return built;
    }
    final built = AppTheme(
      id: CustomTheme.id,
      kind: const CustomThemeKind(),
      background: switch (theme.photo) {
        final photo? => _painterOf(photo),
        null => SceneBackgrounds.of(theme.scene),
      },
      palette: theme.palette,
    );
    _built = (theme, built);
    return built;
  }

  BackgroundPainter _painterOf(ThemePhoto photo) {
    if (_photo case (final file, final painter) when file == photo.file) {
      return painter;
    }
    final painter = ReadableBackground(
      PhotoBackground(
        () => _readPhoto(photo.file),
        lightest: photo.lightest.map(Color.new).toList(),
      ),
      leastVeil: photoLeastVeil,
    );
    _photo = (photo.file, painter);
    return painter;
  }
}
