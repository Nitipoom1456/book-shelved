import 'dart:math' as math;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:material_ui/material_ui.dart';

typedef ScatterFrame = ({Size area, double floor, double top});

@immutable
class ScatterCamera {
  const new({this.scale = 1, this.offset = Offset.zero});

  factory fit(Rect books, ScatterFrame frame) {
    if (books.isEmpty) return home;
    const margin = AppMotion.smashFitMargin;
    final wide = (frame.area.width - 2 * margin) / books.width;
    final reach = frame.floor - books.top;
    final tall = reach <= 0
        ? double.infinity
        : (frame.floor - frame.top - margin) / reach;
    final double s = math.min(1, math.min(wide, tall));
    return ScatterCamera(
      scale: s,
      offset: Offset(
        frame.area.width / 2 - books.center.dx * s,
        frame.floor * (1 - s),
      ),
    ).clamped(books, frame);
  }

  factory lerp(ScatterCamera a, ScatterCamera b, double t) => ScatterCamera(
    scale: lerpDouble(a.scale, b.scale, t)!,
    offset: Offset.lerp(a.offset, b.offset, t)!,
  );

  static const home = ScatterCamera();

  final double scale;
  final Offset offset;

  Offset toScreen(Offset world) => world * scale + offset;

  Offset toWorld(Offset screen) => (screen - offset) / scale;

  Matrix4 get matrix => Matrix4.identity()
    ..translateByDouble(offset.dx, offset.dy, 0, 1)
    ..scaleByDouble(scale, scale, 1, 1);

  ScatterCamera shifted(Offset by) =>
      ScatterCamera(scale: scale, offset: offset + by);

  ScatterCamera zoom(double to, {required Offset focal}) {
    final anchor = toWorld(focal);
    return ScatterCamera(scale: to, offset: focal - anchor * to);
  }

  ScatterCamera clamped(Rect books, ScatterFrame frame) {
    final s = clampDouble(
      scale,
      AppMotion.smashMinZoom,
      AppMotion.smashMaxZoom,
    );
    final content = _content(books, frame);
    final width = frame.area.width;
    final dx = content.width * s <= width
        ? width / 2 - content.center.dx * s
        : clampDouble(offset.dx, width - content.right * s, -content.left * s);
    final floorOnLine = frame.floor * (1 - s);
    final dy = clampDouble(
      offset.dy,
      floorOnLine,
      math.max(floorOnLine, -content.top * s),
    );
    return ScatterCamera(scale: s, offset: Offset(dx, dy));
  }

  bool canPan(Rect books, ScatterFrame frame) {
    final content = _content(books, frame);
    return content.width * scale > frame.area.width + _slack ||
        -content.top * scale > frame.floor * (1 - scale) + _slack;
  }

  static Rect _content(Rect books, ScatterFrame frame) {
    final view = Rect.fromLTRB(0, 0, frame.area.width, frame.floor);
    return books.isEmpty ? view : books.expandToInclude(view);
  }

  static const _slack = 0.5;

  @override
  bool operator ==(Object other) =>
      other is ScatterCamera && other.scale == scale && other.offset == offset;

  @override
  int get hashCode => Object.hash(scale, offset);

  @override
  String toString() => 'ScatterCamera($scale, $offset)';
}
