import 'dart:io';

import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:material_ui/material_ui.dart';

class CoverThumbnail extends StatelessWidget {
  const new({
    required this.seed,
    required this.width,
    super.key,
    this.coverUrl,
    this.coverPath,
  });

  final String seed;
  final double width;
  final String? coverUrl;
  final String? coverPath;

  static const double aspectRatio = 2 / 3;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(color: SpineColors.coverlessFor(seed));
    Widget failed(BuildContext context, Object error, StackTrace? stack) =>
        placeholder;
    final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context)).ceil();
    final image = switch ((coverPath, coverUrl)) {
      (final path?, _) => Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        errorBuilder: failed,
      ),
      (_, final url?) => Image.network(
        url,
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        errorBuilder: failed,
      ),
      _ => placeholder,
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.of(context).sm),
      child: SizedBox(
        width: width,
        height: width / aspectRatio,
        child: ExcludeSemantics(child: image),
      ),
    );
  }
}
