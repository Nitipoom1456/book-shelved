import 'dart:io';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

class BookCover extends StatelessWidget {
  const new({required this.book, required this.width, super.key});

  static const titleMaxLines = 6;

  final Book book;
  final double width;

  static Size sizeFor(double width) =>
      Size(width, width / CoverThumbnail.aspectRatio);

  @override
  Widget build(BuildContext context) {
    final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context)).ceil();
    Widget blank(BuildContext context, Object error, StackTrace? stack) =>
        const SizedBox.shrink();
    final image = switch ((book.coverPath, book.coverUrl)) {
      (final path?, _) => Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        errorBuilder: blank,
      ),
      (_, final url?) => Image.network(
        url,
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        errorBuilder: blank,
      ),
      _ => null,
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.of(context).md),
      child: SizedBox.fromSize(
        size: sizeFor(width),
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _TitleCard(book: book),
              ?image,
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleCard extends StatelessWidget {
  const new({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final color = SpineColors.of(book);
    final ink = switch (ThemeData.estimateBrightnessForColor(color)) {
      Brightness.dark => AppColors.dark.textPrimary,
      Brightness.light => AppColors.light.textPrimary,
    };
    return ColoredBox(
      color: color,
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.of(context).lg),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: Text(
            book.title,
            maxLines: BookCover.titleMaxLines,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.of(context).bookTitle.copyWith(color: ink),
          ),
        ),
      ),
    );
  }
}
