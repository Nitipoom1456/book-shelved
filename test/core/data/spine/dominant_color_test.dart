import 'dart:typed_data';

import 'package:book_shelved/core/data/spine/dominant_color.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _pixels(List<(int argb, int count)> runs) {
  final bytes = <int>[];
  for (final (argb, count) in runs) {
    for (var i = 0; i < count; i++) {
      bytes.addAll([
        (argb >> 16) & 0xFF,
        (argb >> 8) & 0xFF,
        argb & 0xFF,
        (argb >> 24) & 0xFF,
      ]);
    }
  }
  return Uint8List.fromList(bytes);
}

void main() {
  test('returns the color of a single-color image', () {
    expect(dominantColor(_pixels([(0xFF3F4A6B, 16)])), 0xFF3F4A6B);
  });

  test('returns the color that covers the most pixels', () {
    final pixels = _pixels([
      (0xFFC0623E, 30),
      (0xFF3F4A6B, 50),
      (0xFFFFFFFF, 20),
    ]);

    expect(dominantColor(pixels), 0xFF3F4A6B);
  });

  test('averages near-identical shades instead of picking one', () {
    final pixels = _pixels([
      (0xFF404A6A, 10),
      (0xFF424C6C, 10),
      (0xFFC0623E, 15),
    ]);

    expect(dominantColor(pixels), 0xFF414B6B);
  });

  test('ignores transparent pixels', () {
    final pixels = _pixels([(0x00FFFFFF, 90), (0xFF8E5A7A, 10)]);

    expect(dominantColor(pixels), 0xFF8E5A7A);
  });

  test('returns an opaque color', () {
    final color = dominantColor(_pixels([(0xC0D6A93F, 4)]))!;

    expect(color >> 24, 0xFF);
  });

  test('returns null when there is nothing opaque', () {
    expect(dominantColor(_pixels([(0x00000000, 10)])), isNull);
    expect(dominantColor(Uint8List(0)), isNull);
  });

  test('ignores a trailing partial pixel', () {
    final pixels = Uint8List.fromList([
      ..._pixels([(0xFF4E6E58, 3)]),
      0xFF,
      0xFF,
    ]);

    expect(dominantColor(pixels), 0xFF4E6E58);
  });
}
