import 'dart:ui' show lerpDouble;

import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/features/splash/splash_reveal.dart';
import 'package:material_ui/material_ui.dart';

class SplashTarget {
  const new({
    required this.center,
    required this.size,
    required this.angle,
    required this.spine,
  });

  final Offset center;
  final Size size;
  final double angle;
  final BoundSpinePainter spine;
}

class SplashPainter extends CustomPainter {
  new({
    required this.reveal,
    required this.targets,
    required this.background,
    required this.mark,
    required this.shadows,
  }) : super(repaint: reveal);

  final SplashReveal reveal;
  final List<SplashTarget> targets;
  final Color background;
  final Color mark;
  final List<BoxShadow> shadows;

  static Rect markRect(Size size) => Rect.fromCenter(
    center: size.center(Offset.zero),
    width: AppSizes.splashMark,
    height: AppSizes.splashMark,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (reveal.done) return;
    final logo = BrandMark.booksIn(markRect(size));
    final timeline = reveal.timeline;
    final t = reveal.elapsed;
    if (!reveal.started || !timeline.grows) {
      final opacity = reveal.started ? timeline.cover(t) : 1.0;
      canvas.drawRect(Offset.zero & size, _fill(background, opacity));
      for (final book in logo) {
        _paintLogoBook(canvas, book, opacity);
      }
      return;
    }
    for (final (index, book) in logo.indexed) {
      if (index < targets.length) {
        if (!timeline.handedOff(t)) {
          _morph(
            canvas,
            book,
            targets[index],
            grown: timeline.grow(t),
            tint: timeline.tint(t),
          );
        }
      } else {
        _paintLogoBook(canvas, book, timeline.logoOpacity(index, t));
      }
    }
  }

  void _paintLogoBook(Canvas canvas, MarkBook book, double opacity) {
    if (opacity <= 0) return;
    final paint = _fill(mark, opacity);
    canvas
      ..drawRRect(book.body, paint)
      ..drawRRect(book.pages, paint);
  }

  void _morph(
    Canvas canvas,
    MarkBook book,
    SplashTarget target, {
    required double grown,
    required double tint,
  }) {
    final spine = target.spine;
    final from = book.body.outerRect.expandToInclude(book.pages.outerRect);
    double towards(double a, double b) => lerpDouble(a, b, grown)!;
    final width = towards(from.width, target.size.width);
    final height = towards(from.height, target.size.height);
    final bodyWidth = towards(book.body.width, target.size.width);
    final pagesWidth = towards(book.pages.width, SpineMetrics.pageBlockWidth);
    final pagesHeight = towards(book.pages.height, target.size.height);
    final bodyRadius = Radius.circular(
      towards(book.body.tlRadiusX, spine.radius),
    );
    final pagesRadius = book.pages.tlRadiusX;
    final pagesInner = Radius.circular(towards(pagesRadius, 0));
    final pagesOuter = Radius.circular(towards(pagesRadius, spine.radius));
    final left = -width / 2;
    final top = -height / 2;
    final bodyRect = Rect.fromLTWH(left, top, bodyWidth, height);
    final body = RRect.fromRectAndRadius(bodyRect, bodyRadius);
    final pages = RRect.fromRectAndCorners(
      Rect.fromLTWH(
        left + width - pagesWidth,
        -pagesHeight / 2,
        pagesWidth,
        pagesHeight,
      ),
      topLeft: pagesInner,
      bottomLeft: pagesInner,
      topRight: pagesOuter,
      bottomRight: pagesOuter,
    );
    final center = Offset.lerp(from.center, target.center, grown)!;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(target.angle * grown);
    for (final shadow in shadows) {
      canvas.drawRRect(
        body.shift(shadow.offset).inflate(shadow.spreadRadius),
        shadow.toPaint()
          ..color = shadow.color.withValues(alpha: shadow.color.a * tint),
      );
    }
    canvas
      ..drawRRect(
        body,
        Paint()..color = Color.lerp(mark, spine.fadedCover, tint)!,
      )
      ..save()
      ..clipRRect(body);
    final details = _fill(spine.headband, tint);
    canvas
      ..drawRect(
        Rect.fromLTWH(
          left + bodyWidth * SpineMetrics.headbandStart,
          top,
          SpineMetrics.headbandWidth,
          height,
        ),
        details,
      )
      ..drawRect(
        Rect.fromLTWH(
          left,
          top + height - SpineMetrics.bottomEdgeHeight,
          bodyWidth,
          SpineMetrics.bottomEdgeHeight,
        ),
        _fill(spine.bottomEdge, tint),
      )
      ..restore()
      ..drawRRect(
        pages,
        Paint()..color = Color.lerp(mark, spine.agedPageBlock, tint)!,
      );
    if (tint > 0 &&
        (spine.photo != null ||
            spine.finish != SpineFinish.plain ||
            spine.dustSpecks > 0)) {
      canvas
        ..saveLayer(bodyRect, _fill(mark, tint))
        ..clipRRect(body)
        ..translate(left, top);
      final face = Size(bodyWidth, height);
      spine
        ..paintPhoto(canvas, face)
        ..paintFinish(canvas, face)
        ..paintDust(canvas, face);
      canvas.restore();
    }
    canvas.translate(left, top);
    spine.paintEdge(canvas, Size(width, height), opacity: tint * grown);
    canvas.restore();
  }

  static Paint _fill(Color color, double opacity) =>
      Paint()..color = color.withValues(alpha: color.a * opacity);

  @override
  bool shouldRepaint(SplashPainter oldDelegate) =>
      reveal != oldDelegate.reveal ||
      targets != oldDelegate.targets ||
      background != oldDelegate.background ||
      mark != oldDelegate.mark ||
      shadows != oldDelegate.shadows;
}
