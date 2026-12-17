import 'dart:math';

import 'package:book_shelved/core/design_system/themes/christmas/christmas_colors.dart';
import 'package:material_ui/material_ui.dart';

abstract final class ChristmasShapes {
  static final _fill = Paint();
  static final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static double twinkle(double seconds, double phase) =>
      0.55 + 0.45 * (0.5 + 0.5 * cos(2 * pi * (seconds / 2.4 + phase)));

  static void snowflake(
    Canvas canvas,
    Offset center,
    double arm, {
    double angle = 0,
    double opacity = 1,
  }) {
    final unit = arm / 44;
    _stroke.color = ChristmasColors.snow.withValues(alpha: opacity);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle);
    for (var i = 0; i < 6; i++) {
      _stroke.strokeWidth = 5 * unit;
      canvas.drawLine(Offset.zero, Offset(0, -44 * unit), _stroke);
      _stroke.strokeWidth = 4 * unit;
      for (final (at, spread, reach) in const [
        (28.0, 10.0, 38.0),
        (16.0, 8.0, 23.0),
      ]) {
        canvas
          ..drawLine(
            Offset(0, -at * unit),
            Offset(-spread * unit, -reach * unit),
            _stroke,
          )
          ..drawLine(
            Offset(0, -at * unit),
            Offset(spread * unit, -reach * unit),
            _stroke,
          );
      }
      canvas.rotate(pi / 3);
    }
    canvas.restore();
  }

  static void bulb(
    Canvas canvas,
    Offset center,
    Color color, {
    required double unit,
    required double glow,
    bool capped = true,
  }) {
    _fill.color = color.withValues(alpha: 0.35 * glow);
    canvas.drawCircle(center, 7 * unit, _fill);
    if (capped) {
      _fill.color = ChristmasColors.wire;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(0, -4.8 * unit),
            width: 5 * unit,
            height: 3 * unit,
          ),
          Radius.circular(unit),
        ),
        _fill,
      );
    }
    _fill.color = color.withValues(alpha: 0.5 + 0.5 * glow);
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 0.5 * unit),
        width: (capped ? 7.2 : 6) * unit,
        height: (capped ? 9.2 : 6) * unit,
      ),
      _fill,
    );
  }

  static Path _starPath(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final reach = i.isEven ? radius : radius * 0.44;
      final angle = -pi / 2 + i * pi / 5;
      final point = center + Offset(cos(angle), sin(angle)) * reach;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  static void star(
    Canvas canvas,
    Offset center,
    double radius, {
    double glow = 1,
    double angle = 0,
  }) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle);
    _fill.color = ChristmasColors.glow.withValues(alpha: 0.28 * glow);
    canvas.drawCircle(Offset.zero, radius * (1 + 0.08 * glow), _fill);
    final shape = _starPath(Offset.zero, radius * 0.95);
    _fill.color = ChristmasColors.gold;
    _stroke
      ..color = ChristmasColors.goldDeep
      ..strokeWidth = radius / 19;
    canvas
      ..drawPath(shape, _fill)
      ..drawPath(shape, _stroke)
      ..restore();
  }

  static void bauble(
    Canvas canvas,
    Offset hook,
    double radius,
    Color color, {
    double drop = 8,
  }) {
    final center = hook.translate(0, drop + radius * 0.4 + radius);
    _stroke
      ..color = ChristmasColors.wire
      ..strokeWidth = radius / 7;
    canvas.drawLine(hook, hook.translate(0, drop), _stroke);
    _fill.color = ChristmasColors.goldDeep;
    canvas.drawRect(
      Rect.fromCenter(
        center: hook.translate(0, drop + radius * 0.2),
        width: radius * 0.72,
        height: radius * 0.44,
      ),
      _fill,
    );
    _fill.color = color;
    canvas.drawCircle(center, radius, _fill);
    _fill.color = ChristmasColors.snow.withValues(alpha: 0.7);
    canvas.drawCircle(
      center.translate(-radius * 0.3, -radius * 0.42),
      radius * 0.28,
      _fill,
    );
  }

  static void gift(Canvas canvas, Rect box, Color ribbon) {
    final unit = box.width / 44;
    final body = Rect.fromLTRB(
      box.left + unit,
      box.top + 14 * unit,
      box.right - unit,
      box.bottom,
    );
    final lid = Rect.fromLTWH(
      box.left,
      box.top + 12 * unit,
      box.width,
      9 * unit,
    );
    _fill.color = ChristmasColors.giftBox;
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(3 * unit)),
      _fill,
    );
    _fill.color = ChristmasColors.snow;
    final lidShape = RRect.fromRectAndRadius(lid, Radius.circular(2 * unit));
    _stroke
      ..color = ChristmasColors.giftEdge
      ..strokeWidth = unit;
    canvas
      ..drawRRect(lidShape, _fill)
      ..drawRRect(lidShape, _stroke);
    _fill.color = ribbon;
    final middle = box.center.dx;
    canvas.drawRect(
      Rect.fromLTRB(middle - 4 * unit, lid.top, middle + 4 * unit, box.bottom),
      _fill,
    );
    final knot = Offset(middle, lid.top);
    final bow = Path()
      ..moveTo(knot.dx, knot.dy)
      ..cubicTo(
        knot.dx - 16 * unit,
        knot.dy - 14 * unit,
        knot.dx - 20 * unit,
        knot.dy + 2 * unit,
        knot.dx,
        knot.dy,
      )
      ..cubicTo(
        knot.dx + 16 * unit,
        knot.dy - 14 * unit,
        knot.dx + 20 * unit,
        knot.dy + 2 * unit,
        knot.dx,
        knot.dy,
      );
    canvas.drawPath(bow, _fill);
    _fill.color = ChristmasColors.snowShade;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(body.left, box.bottom - 6 * unit, body.right, box.bottom),
        Radius.circular(2 * unit),
      ),
      _fill,
    );
  }

  static Path snowCap(Rect edge, double height, {required int seed}) {
    final random = Random(seed);
    final bumps = max(3, (edge.width / 14).round());
    final step = edge.width / bumps;
    final path = Path()..moveTo(edge.left, edge.top);
    var x = edge.left;
    for (var i = 0; i < bumps; i++) {
      final crest = height * (0.7 + 0.3 * random.nextDouble());
      path.quadraticBezierTo(
        x + step / 2,
        edge.top - crest * 1.25,
        x + step,
        edge.top - height * (0.55 + 0.25 * random.nextDouble()),
      );
      x += step;
    }
    return path
      ..lineTo(edge.right, edge.top)
      ..close();
  }

  static void cap(
    Canvas canvas,
    Rect edge,
    double height, {
    required int seed,
  }) {
    if (height <= 0.2) return;
    _fill.color = ChristmasColors.snow;
    canvas.drawPath(snowCap(edge, height, seed: seed), _fill);
    _stroke
      ..color = ChristmasColors.snowShade
      ..strokeWidth = 1;
    canvas.drawLine(
      edge.topLeft.translate(height * 0.6, 0),
      edge.topRight.translate(-height * 0.6, 0),
      _stroke,
    );
  }
}
