import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_aging.dart';
import 'package:book_shelved/core/design_system/spine/spine_finish_scope.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

class PilePicture {
  const new({
    required this.topFirst,
    required this.finishes,
    required this.now,
    required this.readPhoto,
  });

  static const double _width =
      SpineMetrics.baseLength + 2 * AppMotion.restMaxOffset;

  final List<Book> topFirst;
  final Map<String, SpineFinish> finishes;
  final DateTime now;
  final Future<Uint8List?> Function(String name) readPhoto;

  static double scaleFor(double height) => math.max(
    AppSizes.widgetPileMinScale,
    math.min(
      AppSizes.widgetPile / _width,
      (AppSizes.widgetPile - AppSizes.widgetPileHeadroom) / height,
    ),
  );

  Future<Uint8List> png() async {
    final height = topFirst.fold<double>(
      0,
      (total, book) => total + SpineMetrics.thickness(book),
    );
    final scale = scaleFor(height);
    final top = math.max(
      AppSizes.widgetPileHeadroom,
      AppSizes.widgetPile - height * scale,
    );
    final spines = <(BoundSpinePainter, Size, SpineRestPose, double)>[];
    var y = 0.0;
    for (final book in topFirst) {
      if (top + y * scale > AppSizes.widgetPile) break;
      final size = SpineMetrics.size(book);
      spines.add((
        await _painter(book),
        size,
        SpineRestPose.of(book.id),
        y + size.height / 2,
      ));
      y += size.height;
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(AppSizes.widgetPileDensity)
      ..translate(AppSizes.widgetPile / 2, top)
      ..scale(scale);
    for (final (painter, size, pose, middle) in spines.reversed) {
      canvas
        ..save()
        ..translate(pose.offsetX, middle)
        ..rotate(pose.rotation)
        ..translate(-size.width / 2, -size.height / 2);
      final edge = RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(painter.radius),
      );
      for (final shadow in AppElevation.light.low) {
        canvas.drawRRect(edge.shift(shadow.offset), shadow.toPaint());
      }
      painter.paint(canvas, size);
      canvas.restore();
    }
    final picture = recorder.endRecording();
    const side = AppSizes.widgetPile * AppSizes.widgetPileDensity;
    final image = await picture.toImage(side.round(), side.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    for (final (painter, _, _, _) in spines) {
      painter.photo?.dispose();
    }
    return bytes!.buffer.asUint8List();
  }

  Future<BoundSpinePainter> _painter(Book book) async {
    const colors = AppColors.light;
    return BoundSpinePainter(
      cover: SpineColors.of(book),
      pageBlock: colors.spinePageBlock,
      radius: AppRadii.standard.xs,
      age: SpineAging.of(book.dongSince, now),
      pageAged: colors.spinePageAged,
      edge: colors.borderCover,
      dust: colors.spineDust,
      dustSeed: StableSeed.hash(book.id, salt: BookSpine.dustSalt),
      photo: await _photo(book.spinePhoto),
      finish: SpineFinishScope.shown(book, piles: finishes),
    );
  }

  Future<ui.Image?> _photo(String? name) async {
    final bytes = name == null ? null : await readPhoto(name);
    if (bytes == null) return null;
    return await SpinePhotos.decode(
      bytes,
      height: (AppSizes.widgetPile * AppSizes.widgetPileDensity).round(),
    );
  }
}
