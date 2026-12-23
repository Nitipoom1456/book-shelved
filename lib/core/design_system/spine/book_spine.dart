import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/spine/spine_aging.dart';
import 'package:book_shelved/core/design_system/spine/spine_finish_painter.dart';
import 'package:book_shelved/core/design_system/spine/spine_finish_scope.dart';
import 'package:book_shelved/core/design_system/spine/spine_ghost.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:book_shelved/core/design_system/spine/spine_shine.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class BookSpine extends StatelessWidget {
  const new({
    required this.book,
    super.key,
    this.baseLength = SpineMetrics.baseLength,
    this.age = 0,
    this.detailed = true,
    this.finish,
  });

  static const dustSalt = 0xd057;

  final Book book;
  final double baseLength;
  final double age;
  final bool detailed;
  final SpineFinish? finish;

  static Object heroTag(String bookId) => 'book-spine/$bookId';

  static String semanticLabel(Book book) =>
      [book.title, ...book.authors].join(', ');

  static double ghostOf(Book book) => book.status == BookStatus.wish ? 1 : 0;

  static List<BoxShadow>? _fade(List<BoxShadow> shadows, double opacity) {
    if (opacity >= 1) return shadows;
    if (opacity <= 0) return null;
    return [
      for (final shadow in shadows)
        BoxShadow(
          color: shadow.color.withValues(alpha: shadow.color.a * opacity),
          offset: shadow.offset,
          blurRadius: shadow.blurRadius,
          spreadRadius: shadow.spreadRadius,
          blurStyle: shadow.blurStyle,
        ),
    ];
  }

  static BoundSpinePainter painterFor(
    BuildContext context,
    Book book, {
    double age = 0,
    double? ghost,
    bool detailed = true,
    SpineFinish? finish,
    ValueListenable<double>? shine,
  }) {
    final colors = AppColors.of(context);
    return BoundSpinePainter(
      cover: SpineColors.of(book),
      pageBlock: colors.spinePageBlock,
      radius: AppRadii.of(context).xs,
      age: age,
      pageAged: colors.spinePageAged,
      edge: colors.borderCover,
      dust: detailed ? colors.spineDust : null,
      dustSeed: StableSeed.hash(book.id, salt: dustSalt),
      ghost: ghost ?? ghostOf(book),
      photo: SpinePhotoScope.of(context, book),
      finish: finish ?? SpineFinishScope.of(context, book),
      textured: detailed,
      shine: shine,
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = AppRadii.of(context).xs;
    final ghost = SpineGhostScope.maybeOf(context) ?? ghostOf(book);
    final finish = this.finish ?? SpineFinishScope.of(context, book);
    Widget paint([ValueListenable<double>? shine]) => CustomPaint(
      size: SpineMetrics.size(book, baseLength: baseLength),
      painter: painterFor(
        context,
        book,
        age: age,
        ghost: ghost,
        detailed: detailed,
        finish: finish,
        shine: shine,
      ),
    );
    final shines =
        finish == SpineFinish.foil &&
        detailed &&
        !AppMotion.reduceMotion(context);
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel(book),
      child: Hero(
        tag: heroTag(book.id),
        transitionOnUserGestures: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: detailed
                ? _fade(AppElevation.of(context).low, 1 - ghost)
                : null,
          ),
          child: shines ? SpineShine(builder: paint) : paint(),
        ),
      ),
    );
  }
}

class BoundSpinePainter extends CustomPainter {
  const new({
    required this.cover,
    required this.pageBlock,
    required this.radius,
    this._age = 0,
    this.pageAged,
    this.edge,
    this.dust,
    this.dustSeed = 0,
    this.ghost = 0,
    this.photo,
    this.finish = SpineFinish.plain,
    this.textured = true,
    this.shine,
  }) : super(repaint: shine);

  final Color cover;
  final Color pageBlock;
  final double radius;
  final double _age;
  final Color? pageAged;
  final Color? edge;
  final Color? dust;
  final int dustSeed;
  final double ghost;
  final ui.Image? photo;
  final SpineFinish finish;
  final bool textured;
  final ValueListenable<double>? shine;

  double get age => ghost > 0 ? 0 : _age;

  Color get fadedCover =>
      Color.lerp(cover, pageBlock, SpineAging.maxFade * age)!;

  Color get headband =>
      _shiftLightness(fadedCover, SpineMetrics.headbandLightening);

  Color get bottomEdge =>
      _shiftLightness(fadedCover, -SpineMetrics.bottomEdgeDarkening);

  Color get agedPageBlock => switch (pageAged) {
    final aged? => Color.lerp(pageBlock, aged, age)!,
    null => pageBlock,
  };

  Color? get edgeInk {
    final edge = this.edge;
    if (edge == null || edge.a == 0 || ghost >= 1) return null;
    if (photo == null && !SpineMetrics.isNearWhite(fadedCover)) return null;
    return edge.withValues(alpha: edge.a * (1 - ghost));
  }

  int get dustSpecks => dust == null
      ? 0
      : (SpineAging.maxDustSpecks * age).round().clamp(
          0,
          SpineAging.maxDustSpecks,
        );

  static Color _shiftLightness(Color color, double delta) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + delta).clamp(0.0, 1.0)).toColor();
  }

  double get bodyOpacity => 1 - (1 - SpineGhost.opacity) * ghost;

  Color get ghostOutline {
    final hsl = HSLColor.fromColor(cover);
    return hsl
        .withLightness(
          hsl.lightness.clamp(
            SpineGhost.outlineMinLightness,
            SpineGhost.outlineMaxLightness,
          ),
        )
        .toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (ghost <= 0) {
      paintBody(canvas, size);
      return paintEdge(canvas, size);
    }
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = Color.fromRGBO(0, 0, 0, bodyOpacity),
    );
    paintBody(canvas, size);
    canvas.restore();
    paintEdge(canvas, size);
    paintOutline(canvas, size);
  }

  void paintEdge(Canvas canvas, Size size, {double opacity = 1}) {
    final ink = edgeInk;
    if (ink == null) return;
    const inset = AppSizes.hairline / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(inset),
        Radius.circular(math.max(0, radius - inset)),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSizes.hairline
        ..color = ink.withValues(alpha: ink.a * opacity),
    );
  }

  void paintOutline(Canvas canvas, Size size) {
    const inset = SpineGhost.outlineWidth / 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(inset),
          Radius.circular(math.max(0, radius - inset)),
        ),
      );
    canvas.drawPath(
      SpineGhost.dashed(outline),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = SpineGhost.outlineWidth
        ..color = ghostOutline.withValues(alpha: ghostOutline.a * ghost),
    );
  }

  void paintBody(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(bounds, Radius.circular(radius)))
      ..drawRect(bounds, Paint()..color = fadedCover);
    if (photo == null) {
      _paintBands(canvas, size);
    } else {
      paintPhoto(canvas, size);
    }
    canvas.drawRect(
      Rect.fromLTWH(
        size.width - SpineMetrics.pageBlockWidth,
        0,
        SpineMetrics.pageBlockWidth,
        size.height,
      ),
      Paint()..color = agedPageBlock,
    );
    paintFinish(canvas, size);
    paintDust(canvas, size);
    canvas.restore();
  }

  void _paintBands(Canvas canvas, Size size) {
    canvas
      ..drawRect(
        Rect.fromLTWH(
          size.width * SpineMetrics.headbandStart,
          0,
          SpineMetrics.headbandWidth,
          size.height,
        ),
        Paint()..color = headband,
      )
      ..drawRect(
        Rect.fromLTWH(
          0,
          size.height - SpineMetrics.bottomEdgeHeight,
          size.width,
          SpineMetrics.bottomEdgeHeight,
        ),
        Paint()..color = bottomEdge,
      );
  }

  void paintPhoto(Canvas canvas, Size size) {
    final photo = this.photo;
    if (photo == null) return;
    final length = size.width - SpineMetrics.pageBlockWidth;
    canvas
      ..save()
      ..translate(0, size.height)
      ..rotate(-math.pi / 2)
      ..drawImageRect(
        photo,
        Offset.zero & Size(photo.width.toDouble(), photo.height.toDouble()),
        Rect.fromLTWH(0, 0, size.height, length),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore()
      ..drawRect(
        Rect.fromLTWH(0, 0, length, size.height),
        Paint()
          ..color = pageBlock.withValues(
            alpha: pageBlock.a * SpineAging.maxFade * age,
          ),
      );
  }

  double board(double thickness) => SpineFinishes.boardOf(finish, thickness);

  void paintFinish(Canvas canvas, Size size) {
    if (finish == SpineFinish.plain || photo != null) return;
    SpineFinishPainter(
      finish: finish,
      cover: fadedCover,
      seed: dustSeed,
      strength: 1 - ghost,
      age: age,
      textured: textured,
      shine: shine?.value ?? SpineFinishes.foilRestingShine,
    ).paint(canvas, size);
  }

  void paintDust(Canvas canvas, Size size) {
    final dust = this.dust;
    final specks = dustSpecks;
    if (dust == null || specks == 0) return;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, SpineAging.dustFilmHeight),
      Paint()
        ..color = dust.withValues(
          alpha: dust.a * SpineAging.dustFilmOpacity * age,
        ),
    );
    final paint = Paint()..color = dust;
    for (final speck in SpineAging.dust(dustSeed, size).take(specks)) {
      canvas.drawCircle(speck.center, speck.radius, paint);
    }
  }

  @override
  bool shouldRepaint(BoundSpinePainter oldDelegate) =>
      cover != oldDelegate.cover ||
      pageBlock != oldDelegate.pageBlock ||
      radius != oldDelegate.radius ||
      age != oldDelegate.age ||
      pageAged != oldDelegate.pageAged ||
      edge != oldDelegate.edge ||
      dust != oldDelegate.dust ||
      dustSeed != oldDelegate.dustSeed ||
      ghost != oldDelegate.ghost ||
      photo != oldDelegate.photo ||
      finish != oldDelegate.finish ||
      textured != oldDelegate.textured ||
      shine != oldDelegate.shine;
}
