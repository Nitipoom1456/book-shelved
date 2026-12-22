import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:material_ui/material_ui.dart';

abstract final class SpineMetrics {
  static const minThickness = 14.0;
  static const maxThickness = 56.0;
  static const unknownThickness = 28.0;
  static const thicknessBase = 10.0;
  static const thicknessPerPage = 0.075;

  static const baseLength = 280.0;
  static const referenceScreenWidth = 393.0;
  static const minLengthFactor = 0.94;
  static const maxLengthFactor = 1.06;
  static const _lengthSalt = 0x5ee1;

  static const headbandStart = 0.12;
  static const headbandWidth = 6.0;
  static const headbandLightening = 0.06;
  static const bottomEdgeHeight = 2.0;
  static const bottomEdgeDarkening = 0.03;
  static const pageBlockWidth = 10.0;
  static const depthFactor = 0.35;
  static const coverBoard = 2.0;

  static double thickness(int? pageCount) {
    if (pageCount == null || pageCount <= 0) return unknownThickness;
    return (thicknessBase + pageCount * thicknessPerPage).clamp(
      minThickness,
      maxThickness,
    );
  }

  static double lengthFactor(String bookId) =>
      minLengthFactor +
      (maxLengthFactor - minLengthFactor) *
          StableSeed.unit(bookId, salt: _lengthSalt);

  static double baseLengthFor(double screenWidth) =>
      baseLength * screenWidth / referenceScreenWidth;

  static Size size(Book book, {double baseLength = baseLength}) =>
      Size(baseLength * lengthFactor(book.id), thickness(book.pageCount));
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
