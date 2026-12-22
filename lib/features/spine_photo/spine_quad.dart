import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/rendering.dart';

class SpineQuad extends Equatable {
  const new({
    required this.topLeft,
    required this.topRight,
    required this.bottomRight,
    required this.bottomLeft,
  });

  factory rect(Rect rect) => SpineQuad(
    topLeft: rect.topLeft,
    topRight: rect.topRight,
    bottomRight: rect.bottomRight,
    bottomLeft: rect.bottomLeft,
  );

  factory of(List<Offset> corners) {
    final [topLeft, topRight, bottomRight, bottomLeft] = corners;
    return SpineQuad(
      topLeft: topLeft,
      topRight: topRight,
      bottomRight: bottomRight,
      bottomLeft: bottomLeft,
    );
  }

  static const _flat = 1e-9;

  final Offset topLeft;
  final Offset topRight;
  final Offset bottomRight;
  final Offset bottomLeft;

  List<Offset> get corners => [topLeft, topRight, bottomRight, bottomLeft];

  Size get size => Size(
    ((topRight - topLeft).distance + (bottomRight - bottomLeft).distance) / 2,
    ((bottomLeft - topLeft).distance + (bottomRight - topRight).distance) / 2,
  );

  bool get convex {
    final points = corners;
    for (var i = 0; i < 4; i++) {
      final a = points[(i + 1) % 4] - points[i];
      final b = points[(i + 2) % 4] - points[(i + 1) % 4];
      if (a.dx * b.dy - a.dy * b.dx <= _flat) return false;
    }
    return true;
  }

  SpineQuad map(Offset Function(Offset corner) change) =>
      SpineQuad.of([for (final corner in corners) change(corner)]);

  SpineQuad withCorner(int index, Offset corner) =>
      SpineQuad.of([...corners]..[index] = corner);

  Size fitted(double maxHeight) {
    final Size(:width, :height) = size;
    final scale = math.min(1, maxHeight / height);
    return Size(
      math.max(1, (width * scale).roundToDouble()),
      math.max(1, (height * scale).roundToDouble()),
    );
  }

  Matrix4 straightenTo(Size target) =>
      Matrix4.diagonal3Values(target.width, target.height, 1)
        ..multiply(Matrix4.inverted(_fromUnit));

  Matrix4 get _fromUnit {
    final a = topRight - bottomRight;
    final b = bottomLeft - bottomRight;
    final c = topLeft - topRight + bottomRight - bottomLeft;
    final det = a.dx * b.dy - b.dx * a.dy;
    final g = (c.dx * b.dy - b.dx * c.dy) / det;
    final h = (a.dx * c.dy - c.dx * a.dy) / det;
    final u = topRight - topLeft + topRight * g;
    final v = bottomLeft - topLeft + bottomLeft * h;
    return Matrix4(
      u.dx,
      u.dy,
      0,
      g,
      v.dx,
      v.dy,
      0,
      h,
      0,
      0,
      1,
      0,
      topLeft.dx,
      topLeft.dy,
      0,
      1,
    );
  }

  @override
  List<Object?> get props => [topLeft, topRight, bottomRight, bottomLeft];
}
