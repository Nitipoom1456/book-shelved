import 'dart:convert';

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/readable_background.dart';
import 'package:book_shelved/core/design_system/themes/scene_backgrounds.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';

enum ThemeScene { still, aurora, rain, dust, snow }

final class ThemePhoto extends Equatable {
  const new({
    required this.file,
    required this.dominant,
    required this.lightest,
  });

  factory fromJson(Map<String, Object?> json) => ThemePhoto(
    file: json['file']! as String,
    dominant: json['dominant']! as int,
    lightest: (json['lightest']! as List<Object?>).cast<int>().toList(),
  );

  final String file;
  final int dominant;
  final List<int> lightest;

  Map<String, Object?> toJson() => {
    'file': file,
    'dominant': dominant,
    'lightest': lightest,
  };

  @override
  List<Object?> get props => [file, dominant, lightest];
}

final class CustomTheme extends Equatable {
  const new({
    this.scene = ThemeScene.aurora,
    this.paletteId = 'rain',
    this.photo,
    this.accentShift = 0,
  });

  factory fromJson(Map<String, Object?> json) => CustomTheme(
    scene: ThemeScene.values.byName(json['scene']! as String),
    paletteId: AppTheme.all
        .firstWhere((theme) => theme.id == json['palette'])
        .id,
    photo: switch (json['photo']) {
      final Map<String, Object?> photo => ThemePhoto.fromJson(photo),
      _ => null,
    },
    accentShift: (json['accent_shift']! as num).toDouble().clamp(
      -AppColors.accentNudge,
      AppColors.accentNudge,
    ),
  );

  static const id = 'custom';

  final ThemeScene scene;
  final String paletteId;
  final ThemePhoto? photo;
  final double accentShift;

  static CustomTheme? tryDecode(String? source) {
    if (source == null) return null;
    try {
      return CustomTheme.fromJson(jsonDecode(source) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }

  String encode() => jsonEncode({
    'scene': scene.name,
    'palette': paletteId,
    'photo': photo?.toJson(),
    'accent_shift': accentShift,
  });

  CustomTheme copyWith({
    ThemeScene? scene,
    String? paletteId,
    ThemePhoto? Function()? photo,
    double? accentShift,
  }) => CustomTheme(
    scene: scene ?? this.scene,
    paletteId: paletteId ?? this.paletteId,
    photo: photo == null ? this.photo : photo(),
    accentShift: accentShift ?? this.accentShift,
  );

  AppColors? get palette => switch (photo) {
    final photo? => AppColors.fromPhoto(
      Color(photo.dominant),
      accentShift: accentShift,
    ),
    null => AppTheme.byId(paletteId).palette,
  };

  @override
  List<Object?> get props => [scene, paletteId, photo, accentShift];
}

abstract final class SceneBackgrounds {
  static final Map<ThemeScene, BackgroundPainter> _painters = {
    for (final scene in ThemeScene.values)
      scene: ReadableBackground(switch (scene) {
        ThemeScene.still => AppTheme.paper.background,
        ThemeScene.aurora => AppTheme.dusk.background,
        ThemeScene.rain => AppTheme.rain.background,
        ThemeScene.dust => AppTheme.cozyLibrary.background,
        ThemeScene.snow => SnowBackground(),
      }),
  };

  static BackgroundPainter of(ThemeScene scene) => _painters[scene]!;
}
