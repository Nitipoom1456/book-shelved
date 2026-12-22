import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:book_shelved/features/spine_photo/spine_quad.dart';

typedef _Side = ({double at, double slope, double score});

typedef _End = ({double at, double slope, double middle});

class SpineDetector {
  new _(this._rgba, this.width, this.height);

  static const workingHeight = 320;
  static const maxSlope = 0.14;
  static const _slopeStep = 0.01;
  static const _maxTaper = 0.06;
  static const _strongEdge = 48.0;
  static const _minEdge = 0.14;
  static const _edgeOverNoise = 1.8;
  static const _minWidth = 0.03;
  static const _minHeight = 0.5;
  static const _endZone = 0.45;
  static const _sideWindow = 0.12;
  static const _widerIsBetter = 0.15;
  static const _inside = 5;
  static const _otherColour = 0.8;
  static const _apart = 3;
  static const _candidates = 14;

  final Uint8List _rgba;
  final int width;
  final int height;

  late final Float32List _across = _edges(1, 0);
  late final Float32List _down = _edges(0, 1);

  static Future<SpineQuad?> detect(
    Uint8List rgba, {
    required int width,
    required int height,
  }) => Isolate.run(() => SpineDetector._(rgba, width, height)._detect());

  SpineQuad? _detect() {
    final sides = _sides();
    if (sides == null) return null;
    final (left, right) = sides;
    final top = _end(left, right, top: true);
    final bottom = _end(left, right, top: false);
    if (top == null || bottom == null) return null;
    final quad = SpineQuad(
      topLeft: _cross(left, top),
      topRight: _cross(right, top),
      bottomRight: _cross(right, bottom),
      bottomLeft: _cross(left, bottom),
    );
    return quad.convex && quad.size.height >= height * _minHeight ? quad : null;
  }

  Float32List _edges(int dx, int dy) {
    final edges = Float32List(width * height);
    for (var y = 1; y < height - 1; y++) {
      for (var x = 1; x < width - 1; x++) {
        final before = ((y - dy) * width + x - dx) * 4;
        final after = ((y + dy) * width + x + dx) * 4;
        var strongest = 0;
        for (var channel = 0; channel < 3; channel++) {
          strongest = math.max(
            strongest,
            (_rgba[after + channel] - _rgba[before + channel]).abs(),
          );
        }
        edges[y * width + x] = math.min(1, strongest / _strongEdge);
      }
    }
    return edges;
  }

  double _xAt(_Side side, double y) => side.at + side.slope * (y - height / 2);

  double _sideScore(double at, double slope) {
    var sum = 0.0;
    var rows = 0;
    for (var y = 1; y < height - 1; y += 2) {
      rows++;
      final x = (at + slope * (y - height / 2)).round();
      if (x > 0 && x < width - 1) sum += _across[y * width + x];
    }
    return sum / rows;
  }

  List<_Side> _verticals() {
    final best = <_Side>[];
    for (var x = 1; x < width - 1; x++) {
      var line = (at: x.toDouble(), slope: 0.0, score: 0.0);
      for (var slope = -maxSlope; slope <= maxSlope; slope += _slopeStep) {
        final score = _sideScore(x.toDouble(), slope);
        if (score > line.score) {
          line = (at: x.toDouble(), slope: slope, score: score);
        }
      }
      best.add(line);
    }
    if (best.isEmpty) return const [];
    final scores = [for (final line in best) line.score]..sort();
    final floor = math.max(
      _minEdge,
      scores[scores.length ~/ 2] * _edgeOverNoise,
    );
    best
      ..removeWhere((line) => line.score < floor)
      ..sort((a, b) => b.score.compareTo(a.score));
    final kept = <_Side>[];
    for (final line in best) {
      if (kept.length == _candidates) break;
      if (kept.every((other) => (other.at - line.at).abs() > _apart)) {
        kept.add(line);
      }
    }
    return kept;
  }

  (_Side, _Side)? _sides() {
    final lines = _verticals();
    (_Side, _Side)? best;
    var bestScore = 0.0;
    for (final left in lines) {
      for (final right in lines) {
        final gap = right.at - left.at;
        if (left.at >= width / 2 ||
            right.at <= width / 2 ||
            gap < height * _minWidth ||
            (left.slope - right.slope).abs() > _maxTaper) {
          continue;
        }
        final score =
            math.min(left.score, right.score) +
            (left.score + right.score) / 2 +
            _widerIsBetter * gap / width -
            _unlike(left, right);
        if (score > bestScore) {
          bestScore = score;
          best = (left, right);
        }
      }
    }
    return best;
  }

  double _unlike(_Side left, _Side right) {
    final middle = _colourAlong(
      (left.at + right.at) / 2,
      (left.slope + right.slope) / 2,
    );
    double from(List<int> colour) => [
      for (final (channel, value) in colour.indexed)
        (value - middle[channel]).abs() / _strongEdge,
    ].reduce(math.max).clamp(0, 1);
    return _otherColour *
        math.max(
          from(_colourAlong(left.at + _inside, left.slope)),
          from(_colourAlong(right.at - _inside, right.slope)),
        );
  }

  List<int> _colourAlong(double at, double slope) => [
    for (var channel = 0; channel < 3; channel++)
      _median([
        for (var y = height ~/ 5; y < height * 4 ~/ 5; y += 2)
          _rgba[(y * width +
                      (at + slope * (y - height / 2)).round().clamp(
                        0,
                        width - 1,
                      )) *
                  4 +
              channel],
      ]),
  ];

  static int _median(List<int> values) => (values..sort())[values.length ~/ 2];

  double _edgeOn(_Side side, int y) {
    final x = _xAt(side, y.toDouble()).round();
    var strongest = 0.0;
    for (var near = x - 1; near <= x + 1; near++) {
      if (near > 0 && near < width - 1) {
        strongest = math.max(strongest, _across[y * width + near]);
      }
    }
    return strongest;
  }

  _End? _end(_Side left, _Side right, {required bool top}) {
    final sums = Float64List(height + 1);
    for (var y = 0; y < height; y++) {
      sums[y + 1] = sums[y] + (_edgeOn(left, y) + _edgeOn(right, y)) / 2;
    }
    final window = (height * _sideWindow).round();
    double sidesFrom(int start) {
      final from = start.clamp(0, height);
      final to = (start + window).clamp(0, height);
      return (sums[to] - sums[from]) / window;
    }

    final zone = (height * _endZone).round();
    final (first, last) = top ? (1, zone) : (height - zone, height - 2);
    _End? best;
    var bestScore = 0.0;
    for (var y = first; y <= last; y++) {
      final above = sidesFrom(y - window);
      final below = sidesFrom(y);
      final starts = top ? below - above : above - below;
      final from = _xAt(left, y.toDouble());
      final to = _xAt(right, y.toDouble());
      final middle = (from + to) / 2;
      for (var slope = -maxSlope; slope <= maxSlope; slope += _slopeStep) {
        final edge = _endScore(
          (at: y.toDouble(), slope: slope, middle: middle),
          from: math.max(1, from.ceil() + 1),
          to: math.min(width - 2, to.floor() - 1),
        );
        if (edge < _minEdge || edge + starts <= bestScore) continue;
        bestScore = edge + starts;
        best = (at: y.toDouble(), slope: slope, middle: middle);
      }
    }
    return best;
  }

  double _endScore(_End end, {required int from, required int to}) {
    if (to < from) return 0;
    var sum = 0.0;
    for (var x = from; x <= to; x++) {
      final y = (end.at + end.slope * (x - end.middle)).round();
      if (y > 0 && y < height - 1) sum += _down[y * width + x];
    }
    return sum / (to - from + 1);
  }

  Offset _cross(_Side side, _End end) {
    final start = side.at - side.slope * height / 2;
    final y =
        (end.at + end.slope * (start - end.middle)) /
        (1 - end.slope * side.slope);
    return Offset(_xAt(side, y), y);
  }
}
