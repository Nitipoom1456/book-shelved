import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

final class SpineEnd {
  const new({
    required this.size,
    required this.cover,
    required this.pages,
    required this.board,
    this.edge,
  });

  final Size size;
  final Color cover;
  final Color pages;
  final double board;
  final Color? edge;

  double get depth => size.width * SpineMetrics.depthFactor;
}

class Turned extends StatelessWidget {
  const new({
    required this.angle,
    required this.end,
    required this.child,
    super.key,
  });

  final double angle;
  final SpineEnd end;
  final Widget child;

  static const _flat = 1e-4;

  static Matrix4 turn(double angle) => angle.abs() < _flat
      ? Matrix4.identity()
      : (Matrix4.identity()
          ..setEntry(3, 2, AppMotion.pileTurnPerspective)
          ..rotateY(angle));

  static bool showsEnd(double angle, Size size) =>
      math.sin(angle.abs()) > AppMotion.pileTurnPerspective * size.width / 2;

  static Matrix4 endFace(double angle, SpineEnd end) {
    final Size(:width, :height) = end.size;
    final depth = end.depth;
    final center = Offset(width / 2, height / 2);
    if (angle > 0) {
      return Matrix4.translationValues(center.dx - width, center.dy, 0)
        ..multiply(turn(angle))
        ..multiply(Matrix4.translationValues(width - center.dx, -center.dy, 0))
        ..multiply(Matrix4.rotationY(-math.pi / 2));
    }
    return Matrix4.translationValues(center.dx + depth, center.dy, 0)
      ..multiply(turn(angle))
      ..multiply(Matrix4.translationValues(-center.dx, -center.dy, 0))
      ..multiply(Matrix4.rotationY(math.pi / 2))
      ..multiply(Matrix4.translationValues(-depth, 0, 0));
  }

  @override
  Widget build(BuildContext context) {
    final depth = end.depth;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Transform(
          alignment: Alignment.center,
          transform: turn(angle),
          child: child,
        ),
        if (showsEnd(angle, end.size))
          Positioned(
            left: angle > 0 ? end.size.width : -depth,
            top: 0,
            width: depth,
            height: end.size.height,
            child: IgnorePointer(
              child: Transform(
                transform: endFace(angle, end),
                child: CustomPaint(painter: _EndPainter(end)),
              ),
            ),
          ),
      ],
    );
  }
}

class _EndPainter extends CustomPainter {
  const new(this.end);

  final SpineEnd end;

  @override
  void paint(Canvas canvas, Size size) {
    final board = end.board;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = end.pages)
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width, board),
        Paint()..color = end.cover,
      )
      ..drawRect(
        Rect.fromLTWH(0, size.height - board, size.width, board),
        Paint()..color = end.cover,
      );
    final edge = end.edge;
    if (edge == null) return;
    canvas.drawRect(
      (Offset.zero & size).deflate(AppSizes.hairline / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSizes.hairline
        ..color = edge,
    );
  }

  @override
  bool shouldRepaint(_EndPainter oldDelegate) =>
      oldDelegate.end.cover != end.cover ||
      oldDelegate.end.pages != end.pages ||
      oldDelegate.end.board != end.board ||
      oldDelegate.end.edge != end.edge ||
      oldDelegate.end.size != end.size;
}
