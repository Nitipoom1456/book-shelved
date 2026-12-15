import 'package:book_shelved/core/design_system/covers/cover_image.dart';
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

  static Future<void> precache(
    BuildContext context, {
    required double width,
    String? coverUrl,
    String? coverPath,
  }) async {
    final provider = coverImage(
      context,
      width: width,
      coverUrl: coverUrl,
      coverPath: coverPath,
    );
    if (provider == null) return;
    await precacheImage(provider, context, onError: (_, _) {});
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(color: SpineColors.coverlessFor(seed));
    Widget failed(BuildContext context, Object error, StackTrace? stack) =>
        placeholder;
    final provider = coverImage(
      context,
      width: width,
      coverUrl: coverUrl,
      coverPath: coverPath,
    );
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
                frameBuilder: fadeInCover,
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
