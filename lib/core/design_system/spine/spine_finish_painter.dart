import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/spine/spine_ghost.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:material_ui/material_ui.dart';

abstract final class SpineFinishes {
  static const threadGap = 2.0;
  static const lineWidth = 0.7;
  static const warpDark = 0.13;
  static const weftDark = 0.09;
  static const threadLight = 0.1;
  static const slubs = 6;
  static const slubLight = 0.1;
  static const slubMaxShare = 0.1;

  static const pebble = 3.2;
  static const pebbleJitter = 0.7;
  static const hideColumns = 65;
  static const hideRows = 40;
  static const hideScale = 3.0;
  static const hideSeed = 46;
  static const creaseDark = 0.13;
  static const creaseLight = 0.08;
  static const leatherSheen = 0.12;
  static const leatherShade = 0.16;
  static const stitchInset = 3.0;
  static const stitchWidth = 1.0;
  static const stitchContrast = 0.3;
  static const stitchOpacity = 0.85;

  static const foilBand = 14.0;
  static const foilTailBand = 6.0;
  static const foilTailStart = 0.86;
  static const foilRule = 1.0;
  static const foilRuleGap = 2.0;
  static const foilTarnish = 0.35;
  static const foilDeep = Color(0xFF8C6420);
  static const foilGold = Color(0xFFCDA349);
  static const foilBright = Color(0xFFFFF3C4);
  static const foilRestingShine = 0.35;
  static const foilShineSpread = 0.35;

  static const board = 3.5;
  static const maxBoardShare = 0.2;
  static const boardLightening = 0.05;
  static const boardDarkening = 0.05;
  static const jointOpacity = 0.4;
  static const backShade = 0.22;
  static const backLight = 0.16;
  static const pageRecess = 1.5;

  static double boardOf(SpineFinish finish, double thickness) =>
      finish == SpineFinish.hardcover
      ? math.min(board, thickness * maxBoardShare)
      : math.min(SpineMetrics.coverBoard, thickness / 4);
}

class SpineFinishPainter {
  const new({
    required this.finish,
    required this.cover,
    required this.seed,
    required this.strength,
    required this.age,
    required this.textured,
    required this.shine,
  });

  final SpineFinish finish;
  final Color cover;
  final int seed;
  final double strength;
  final double age;
  final bool textured;
  final double shine;

  void paint(Canvas canvas, Size size) {
    if (strength <= 0) return;
    final face = Rect.fromLTWH(
      0,
      0,
      size.width - SpineMetrics.pageBlockWidth,
      size.height,
    );
    if (face.width <= 0) return;
    switch (finish) {
      case SpineFinish.plain:
        break;
      case SpineFinish.cloth:
        if (textured) _weave(canvas, face);
      case SpineFinish.leather:
        _round(
          canvas,
          face,
          SpineFinishes.leatherShade,
          SpineFinishes.leatherSheen,
        );
        if (textured) _grain(canvas, face);
        _stitch(canvas, face);
      case SpineFinish.foil:
        _foil(canvas, face);
      case SpineFinish.hardcover:
        _hardcover(canvas, face, size);
    }
  }

  Color _shade(double opacity) =>
      Colors.black.withValues(alpha: opacity * strength);

  Color _light(double opacity) =>
      Colors.white.withValues(alpha: opacity * strength);

  Color _shifted(double lightness) {
    final hsl = HSLColor.fromColor(cover);
    return hsl
        .withLightness((hsl.lightness + lightness).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: strength);
  }

  void _weave(Canvas canvas, Rect face) {
    const gap = SpineFinishes.threadGap;
    List<double> weft(double from) => [
      for (var y = from; y < face.height; y += gap) ...[0, y, face.width, y],
    ];
    final warp = [
      for (var x = gap / 2; x < face.width; x += gap) ...[
        x,
        0.0,
        x,
        face.height,
      ],
    ];
    final random = math.Random(seed);
    final slubs = <double>[];
    for (var i = 0; i < SpineFinishes.slubs; i++) {
      final length =
          random.nextDouble() * SpineFinishes.slubMaxShare * face.width;
      final x = random.nextDouble() * (face.width - length);
      final y = (random.nextDouble() * face.height / gap).floor() * gap;
      slubs.addAll([x, y, x + length, y]);
    }
    _lines(canvas, warp, _shade(SpineFinishes.warpDark));
    _lines(canvas, weft(gap / 2), _shade(SpineFinishes.weftDark));
    _lines(canvas, weft(0), _light(SpineFinishes.threadLight));
    _lines(canvas, slubs, _light(SpineFinishes.slubLight));
  }

  static void _lines(Canvas canvas, List<double> points, Color color) =>
      canvas.drawRawPoints(
        ui.PointMode.lines,
        Float32List.fromList(points),
        Paint()
          ..color = color
          ..strokeWidth = SpineFinishes.lineWidth,
      );

  static final ui.Image _hide = _tanHide();

  static ui.Image _tanHide() {
    const columns = SpineFinishes.hideColumns;
    const rows = SpineFinishes.hideRows;
    const pebble = SpineFinishes.pebble;
    const scale = SpineFinishes.hideScale;
    final random = math.Random(SpineFinishes.hideSeed);
    double jitter() =>
        (random.nextDouble() - 0.5) * pebble * SpineFinishes.pebbleJitter;
    final jitters = [
      for (var i = 0; i < columns * rows; i++) Offset(jitter(), jitter()),
    ];
    Offset corner(int column, int row) =>
        Offset(column * pebble, row * pebble) +
        jitters[(row % rows) * columns + column % columns];
    final creases = <double>[];
    for (var column = -1; column <= columns; column++) {
      for (var row = -1; row <= rows; row++) {
        final from = corner(column, row);
        for (final to in [corner(column + 1, row), corner(column, row + 1)]) {
          creases.addAll([from.dx, from.dy, to.dx, to.dy]);
        }
      }
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(scale)
      ..translate(0, SpineFinishes.lineWidth);
    _lines(
      canvas,
      creases,
      Colors.white.withValues(alpha: SpineFinishes.creaseLight),
    );
    canvas.translate(0, -SpineFinishes.lineWidth);
    _lines(
      canvas,
      creases,
      Colors.black.withValues(alpha: SpineFinishes.creaseDark),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (columns * pebble * scale).round(),
      (rows * pebble * scale).round(),
    );
    picture.dispose();
    return image;
  }

  void _grain(Canvas canvas, Rect face) {
    final random = math.Random(seed);
    final placed =
        Matrix4.translationValues(
          -random.nextDouble() * face.width,
          -random.nextDouble() * face.width,
          0,
        )..scaleByDouble(
          1 / SpineFinishes.hideScale,
          1 / SpineFinishes.hideScale,
          1,
          1,
        );
    canvas.drawRect(
      face,
      Paint()
        ..color = Colors.black.withValues(alpha: strength)
        ..shader = ImageShader(
          _hide,
          TileMode.repeated,
          TileMode.repeated,
          placed.storage,
          filterQuality: FilterQuality.medium,
        ),
    );
  }

  void _round(Canvas canvas, Rect back, double shade, double light) =>
      canvas.drawRect(
        back,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _shade(shade),
              _shade(0),
              _light(light),
              _shade(0),
              _shade(shade),
            ],
            stops: const [0, 0.25, 0.4, 0.6, 1],
          ).createShader(back),
      );

  void _stitch(Canvas canvas, Rect face) {
    final inset = math.min(SpineFinishes.stitchInset, face.height / 4);
    final light = HSLColor.fromColor(cover).lightness < 0.6;
    final thread = _shifted(
      light ? SpineFinishes.stitchContrast : -SpineFinishes.stitchContrast,
    );
    canvas.drawPath(
      SpineGhost.dashed(Path()..addRect(face.deflate(inset))),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = SpineFinishes.stitchWidth
        ..color = thread.withValues(
          alpha: thread.a * SpineFinishes.stitchOpacity,
        ),
    );
  }

  void _foil(Canvas canvas, Rect face) {
    final full = face.width + SpineMetrics.pageBlockWidth;
    const rule = SpineFinishes.foilRule;
    const step = SpineFinishes.foilRuleGap + rule;
    for (final (start, width) in [
      (full * SpineMetrics.headbandStart, SpineFinishes.foilBand),
      (full * SpineFinishes.foilTailStart, SpineFinishes.foilTailBand),
    ]) {
      final band = Rect.fromLTWH(start, 0, width, face.height);
      final foil = Paint()
        ..shader = _gold(band.inflate(step), shine + start / full / 4);
      canvas
        ..drawRect(band, foil)
        ..drawRect(Rect.fromLTWH(start - step, 0, rule, face.height), foil)
        ..drawRect(
          Rect.fromLTWH(band.right + step - rule, 0, rule, face.height),
          foil,
        );
    }
  }

  Shader _gold(Rect area, double center) {
    Color worn(Color color) => Color.lerp(
      color,
      cover,
      SpineFinishes.foilTarnish * age,
    )!.withValues(alpha: strength);
    const spread = SpineFinishes.foilShineSpread;
    final gold = worn(SpineFinishes.foilGold);
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        worn(SpineFinishes.foilDeep),
        gold,
        worn(SpineFinishes.foilBright),
        gold,
        worn(SpineFinishes.foilDeep),
      ],
      stops: [
        for (final offset in [-2 * spread, -spread, 0.0, spread, 2 * spread])
          (center + offset).clamp(0.0, 1.0),
      ],
    ).createShader(area);
  }

  void _hardcover(Canvas canvas, Rect face, Size size) {
    final board = SpineFinishes.boardOf(finish, size.height);
    final back = Rect.fromLTRB(0, board, face.width, size.height - board);
    _round(canvas, back, SpineFinishes.backShade, SpineFinishes.backLight);
    canvas
      ..drawRect(
        Rect.fromLTRB(
          size.width - SpineFinishes.pageRecess,
          board,
          size.width,
          size.height - board,
        ),
        Paint()..color = _shade(SpineFinishes.jointOpacity),
      )
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width, board),
        Paint()..color = _shifted(SpineFinishes.boardLightening),
      )
      ..drawRect(
        Rect.fromLTWH(0, size.height - board, size.width, board),
        Paint()..color = _shifted(-SpineFinishes.boardDarkening),
      );
    _lines(canvas, [
      0,
      back.top,
      size.width,
      back.top,
      0,
      back.bottom,
      size.width,
      back.bottom,
    ], _shade(SpineFinishes.jointOpacity));
  }
}
