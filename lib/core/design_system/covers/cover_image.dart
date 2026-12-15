import 'dart:io';

import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

ImageProvider? coverImage(
  BuildContext context, {
  required double width,
  String? coverUrl,
  String? coverPath,
}) {
  final source = switch ((coverPath, coverUrl)) {
    (final path?, _) => FileImage(File(path)),
    (_, final url?) => context.read<CoverCache>().imageOf(url),
    _ => null,
  };
  if (source == null) return null;
  final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context)).ceil();
  return ResizeImage.resizeIfNeeded(cacheWidth, null, source);
}

Widget fadeInCover(
  BuildContext context,
  Widget child,
  int? frame,
  bool wasSynchronouslyLoaded,
) {
  if (wasSynchronouslyLoaded) return child;
  return AnimatedOpacity(
    opacity: frame == null ? 0 : 1,
    duration: AppMotion.coverFade,
    curve: AppMotion.coverFadeCurve,
    child: child,
  );
}
