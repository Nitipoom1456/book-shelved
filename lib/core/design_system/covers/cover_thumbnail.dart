import 'dart:io';

import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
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

  static Future<void> precache(
    BuildContext context, {
    required double width,
    String? coverUrl,
    String? coverPath,
  }) async {
    final provider = _provider(context, width, coverUrl, coverPath);
    if (provider == null) return;
    await precacheImage(provider, context, onError: (_, _) {});
  }

  static ImageProvider? _provider(
    BuildContext context,
    double width,
    String? coverUrl,
    String? coverPath,
  ) {
    final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context)).ceil();
    ImageProvider resized(ImageProvider source) =>
        ResizeImage.resizeIfNeeded(cacheWidth, null, source);
    return switch ((coverPath, coverUrl)) {
      (final path?, _) => resized(FileImage(File(path))),
      (_, final url?) => resized(NetworkImage(url)),
      _ => null,
    };
  }

  static Widget _fadeIn(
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

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(color: SpineColors.coverlessFor(seed));
    Widget failed(BuildContext context, Object error, StackTrace? stack) =>
        placeholder;
    final provider = _provider(context, width, coverUrl, coverPath);
    final image = provider == null
        ? placeholder
        : Stack(
            fit: StackFit.expand,
            children: [
              placeholder,
              Image(
                image: provider,
                fit: BoxFit.cover,
                errorBuilder: failed,
                frameBuilder: _fadeIn,
              ),
            ],
          );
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
