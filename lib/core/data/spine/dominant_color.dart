import 'dart:typed_data';

const int _bitsPerChannel = 4;
const int _shift = 8 - _bitsPerChannel;
const int _levels = 1 << _bitsPerChannel;
const int _bucketCount = _levels * _levels * _levels;
const _minOpaqueAlpha = 128;
const _opaque = 0xFF000000;

int? dominantColor(Uint8List rgba) {
  final counts = Int32List(_bucketCount);
  final reds = Int32List(_bucketCount);
  final greens = Int32List(_bucketCount);
  final blues = Int32List(_bucketCount);

  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < _minOpaqueAlpha) continue;
    final r = rgba[i];
    final g = rgba[i + 1];
    final b = rgba[i + 2];
    final bucket =
        (r >> _shift) * _levels * _levels +
        (g >> _shift) * _levels +
        (b >> _shift);
    counts[bucket]++;
    reds[bucket] += r;
    greens[bucket] += g;
    blues[bucket] += b;
  }

  var best = -1;
  var bestCount = 0;
  for (var bucket = 0; bucket < _bucketCount; bucket++) {
    if (counts[bucket] > bestCount) {
      best = bucket;
      bestCount = counts[bucket];
    }
  }
  if (best < 0) return null;

  int average(Int32List sums) => (sums[best] / bestCount).round();
  return _opaque | average(reds) << 16 | average(greens) << 8 | average(blues);
}
