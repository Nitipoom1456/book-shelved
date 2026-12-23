import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:material_ui/material_ui.dart';

abstract final class SpineMetrics {
  static const longestMm = 300.0;
  static const minThickness = 8.0;
  static const heavyThickness = 48.0;

  static const baseLength = 345.0;
  static const referenceScreenWidth = 393.0;
  static const maxScreenFactor = 1.5;
  static const estimateJitter = 0.03;
  static const _lengthSalt = 0x5ee1;

  static const headbandStart = 0.12;
  static const headbandWidth = 6.0;
  static const headbandLightening = 0.06;
  static const bottomEdgeHeight = 2.0;
  static const bottomEdgeDarkening = 0.03;
  static const pageBlockWidth = 10.0;
  static const depthFactor = 0.35;
  static const coverBoard = 2.0;
  static const nearWhite = 0.8;

  static bool isNearWhite(Color color) =>
      math.min(color.r, math.min(color.g, color.b)) >= nearWhite;

  static double thickness(Book book, {double baseLength = baseLength}) =>
      math.max(minThickness, book.size.thicknessMm * baseLength / longestMm);

  static double length(Book book, {double baseLength = baseLength}) {
    final size = book.size;
    final jitter = size.source == SizeSource.estimate
        ? 1 +
              estimateJitter *
                  (StableSeed.unit(book.id, salt: _lengthSalt) * 2 - 1)
        : 1.0;
    return math.min(size.heightMm * jitter, longestMm) * baseLength / longestMm;
  }

  static double baseLengthFor(double screenWidth) =>
      baseLength *
      math.min(screenWidth / referenceScreenWidth, maxScreenFactor);

  static Size size(Book book, {double baseLength = baseLength}) => Size(
    length(book, baseLength: baseLength),
    thickness(book, baseLength: baseLength),
  );
}

abstract final class SpineColors {
  static const coverless = [
    Color(0xFF3F4A6B),
    Color(0xFF7FB39A),
    Color(0xFFC0623E),
    Color(0xFF8E5A7A),
    Color(0xFFD6A93F),
    Color(0xFF4E6E58),
  ];

  static Color coverlessFor(String bookId) =>
      coverless[StableSeed.hash(bookId) % coverless.length];

  static Color of(Book book) => switch (book.spineColor) {
    final argb? => Color(argb),
    null => coverlessFor(book.id),
  };
}
