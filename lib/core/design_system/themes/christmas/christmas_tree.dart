import 'dart:math';
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_colors.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_decor.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_shapes.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_snow_cap.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:material_ui/material_ui.dart';

class ChristmasTreeRow extends StatefulWidget {
  const new({required this.bookId, required this.row, super.key, this.top});

  static const starRadius = 17.0;
  static const double headroom = ChristmasSnowCap.maxHeight + starRadius * 1.9;
  static const bulbSpacing = 44.0;
  static const _baubleSalt = 0xba0b;

  final String bookId;
  final int row;
  final Object? top;

  static List<Offset> garland(Size size, int row) {
    final down = row.isEven;
    final start = Offset(down ? 0 : size.width, size.height * 0.22);
    final end = Offset(down ? size.width : 0, size.height * 0.8);
    final control = Offset(size.width / 2, size.height * 0.68);
    Offset at(double t) =>
        start * (1 - t) * (1 - t) + control * 2 * t * (1 - t) + end * t * t;
    final bulbs = max(2, (size.width / bulbSpacing).round());
    return [for (var i = 0; i <= 2 * bulbs; i++) at(i / (2 * bulbs))];
  }

  static List<int> baubles(String bookId, int bulbs) {
    final seed = StableSeed.hash(bookId, salt: _baubleSalt);
    final slots = bulbs - 1;
    final count = min(seed % 3, slots);
    final first = (seed >> 2) % slots;
    final step = slots < 4 ? 1 : 2;
    return [
      for (var k = 0; k < count; k++) 2 * (1 + (first + step * k) % slots),
    ];
  }

  @override
  State<ChristmasTreeRow> createState() => _ChristmasTreeRowState();
}

class _ChristmasTreeRowState extends State<ChristmasTreeRow> {
  static final _wire = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..color = ChristmasColors.garlandWire;

  SnowCapTimeline? _own;
  (Size, String, int)? _stillFor;
  ui.Picture? _still;
  List<Offset> _bulbs = const [];

  void _record(Size size) {
    _still?.dispose();
    final row = widget.row;
    _stillFor = (size, widget.bookId, row);
    final unit = _unit(size);
    final points = ChristmasTreeRow.garland(size, row);
    final bulbs = (points.length - 1) ~/ 2;
    _bulbs = [for (var i = 0; i < bulbs; i++) points[2 * i + 1]];
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    _wire.strokeWidth = 1.4 * unit;
    canvas.drawPath(path, _wire);
    final seed = StableSeed.hash(widget.bookId);
    for (final (k, at) in ChristmasTreeRow.baubles(
      widget.bookId,
      bulbs,
    ).indexed) {
      ChristmasShapes.bauble(
        canvas,
        points[at],
        5.5 * unit,
        (seed >> k).isEven ? ChristmasColors.baubleRed : ChristmasColors.gold,
        drop: 2 * unit,
      );
    }
    _still = recorder.endRecording();
  }

  static double _unit(Size size) => (size.height / 20).clamp(0.6, 1.0);

  @override
  void dispose() {
    _still?.dispose();
    super.dispose();
  }

  SnowCapTimeline get _timeline =>
      SnowCapScope.maybeOf(context) ?? (_own ??= SnowCapTimeline());

  void _paint(
    Canvas canvas,
    Size size,
    double seconds, {
    required bool calm,
    SnowCapTimeline? cap,
  }) {
    final row = widget.row;
    if (_stillFor != (size, widget.bookId, row)) _record(size);
    canvas.drawPicture(_still!);
    final unit = _unit(size);
    for (final (i, bulb) in _bulbs.indexed) {
      ChristmasShapes.bulb(
        canvas,
        bulb,
        ChristmasColors.bulbs[(row + i) % ChristmasColors.bulbs.length],
        unit: unit,
        glow: calm
            ? 1
            : ChristmasShapes.twinkle(seconds, row * 0.37 + i * 0.61),
        capped: false,
      );
    }
    if (cap == null) return;
    final seed = StableSeed.hash(widget.bookId);
    cap.paint(
      canvas,
      Rect.fromLTRB(size.width * 0.06, 0, size.width * 0.94, 0),
      seconds,
      calm: calm,
      seed: seed,
    );
    const radius = ChristmasTreeRow.starRadius;
    ChristmasShapes.star(
      canvas,
      Offset(size.width / 2, -cap.height(seconds, calm: calm) - radius * 0.78),
      radius,
      glow: calm ? 1 : ChristmasShapes.twinkle(seconds, 0.2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = widget.top;
    SnowCapTimeline? cap;
    if (top != null) {
      final time = ThemeClock.maybeOf(context);
      cap = _timeline
        ..restart(top, now: time?.seconds.value ?? 0, calm: time?.calm ?? true);
    }
    return ChristmasLayer(
      paint: (canvas, size, seconds, {required calm}) =>
          _paint(canvas, size, seconds, calm: calm, cap: cap),
    );
  }
}

class ChristmasGifts extends StatelessWidget {
  const new({required this.clear, super.key});

  static const height = 44.0;
  static const _margin = 6.0;

  final double clear;

  static List<Rect> layout(Size size, double clear) {
    final room = size.width / 2 - clear - _margin;
    final big = min(height, room);
    if (big < 20) return const [];
    final small = big * 0.68;
    final floor = size.height;
    final middle = size.width / 2;
    final left = middle - clear - _margin;
    final right = middle + clear + _margin;
    return [
      Rect.fromLTWH(left - big, floor - big, big, big),
      Rect.fromLTWH(
        left - big * 0.84,
        floor - big - small * 0.86,
        small,
        small,
      ),
      Rect.fromLTWH(right, floor - big * 0.82, big * 0.82, big * 0.82),
    ];
  }

  @override
  Widget build(BuildContext context) => ChristmasLayer(
    paint: (canvas, size, seconds, {required calm}) {
      for (final box in layout(size, clear)) {
        ChristmasShapes.gift(canvas, box, ChristmasColors.ribbon);
      }
    },
  );
}

class ChristmasEmptyPile extends StatelessWidget {
  const new({super.key});

  static const size = Size(220, 96);

  static void _paint(
    Canvas canvas,
    Size size,
    double seconds, {
    required bool calm,
  }) {
    final mound = Path()
      ..moveTo(0, size.height)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.52,
        size.width * 0.82,
        size.height * 0.52,
        size.width,
        size.height,
      )
      ..close();
    canvas.drawPath(mound, Paint()..color = ChristmasColors.snowbank);
    ChristmasShapes.gift(
      canvas,
      Rect.fromLTWH(size.width * 0.16, size.height * 0.34, 44, 44),
      ChristmasColors.ribbon,
    );
    ChristmasShapes.gift(
      canvas,
      Rect.fromLTWH(size.width * 0.66, size.height * 0.46, 34, 34),
      ChristmasColors.ribbon,
    );
    ChristmasShapes.star(
      canvas,
      Offset(size.width * 0.5, size.height * 0.64),
      ChristmasTreeRow.starRadius,
      glow: calm ? 1 : ChristmasShapes.twinkle(seconds, 0.2),
      angle: -24 * pi / 180,
    );
  }

  @override
  Widget build(BuildContext context) =>
      const ChristmasLayer(paint: _paint, size: size);
}
