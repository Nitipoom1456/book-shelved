import 'dart:math' as math;

import 'package:equatable/equatable.dart';

enum SizeClass {
  pocket(heightMm: 180, widthMm: 110),
  a5(heightMm: 210, widthMm: 148),
  b5(heightMm: 250, widthMm: 176),
  large(heightMm: 297, widthMm: 210);

  new({required this.heightMm, required this.widthMm});

  factory nearest(double heightMm) => values.reduce(
    (a, b) =>
        (a.heightMm - heightMm).abs() <= (b.heightMm - heightMm).abs() ? a : b,
  );

  factory guess(int? pageCount) => switch (pageCount) {
    null || <= 0 => a5,
    <= pocketPages => pocket,
    <= a5Pages => a5,
    _ => b5,
  };

  static const pocketPages = 160;
  static const a5Pages = 700;

  final double heightMm;
  final double widthMm;
}

enum SizeSource { api, chip, estimate }

class BookDimensions extends Equatable {
  const new({this.heightMm, this.widthMm, this.thicknessMm});

  static const none = BookDimensions();

  final double? heightMm;
  final double? widthMm;
  final double? thicknessMm;

  bool get isEmpty => this == none;

  @override
  List<Object?> get props => [heightMm, widthMm, thicknessMm];
}

class BookSize extends Equatable {
  const new({
    required this.heightMm,
    required this.widthMm,
    required this.thicknessMm,
    required this.sizeClass,
    required this.source,
  });

  factory of({
    BookDimensions dimensions = BookDimensions.none,
    SizeClass? chosen,
    int? pageCount,
  }) {
    final thicknessMm = dimensions.thicknessMm ?? thicknessOf(pageCount);
    final measured = dimensions.heightMm;
    if (chosen == null && measured != null) {
      final nearest = SizeClass.nearest(measured);
      return BookSize(
        heightMm: measured,
        widthMm: dimensions.widthMm ?? nearest.widthMm,
        thicknessMm: thicknessMm,
        sizeClass: nearest,
        source: SizeSource.api,
      );
    }
    final sizeClass = chosen ?? SizeClass.guess(pageCount);
    return BookSize(
      heightMm: sizeClass.heightMm,
      widthMm: sizeClass.widthMm,
      thicknessMm: thicknessMm,
      sizeClass: sizeClass,
      source: chosen == null ? SizeSource.estimate : SizeSource.chip,
    );
  }

  static const coverMm = 3.0;
  static const pageMm = 0.06;
  static const assumedPageCount = 240;
  static const thickestMm = 150.0;

  final double heightMm;
  final double widthMm;
  final double thicknessMm;
  final SizeClass sizeClass;
  final SizeSource source;

  static double thicknessOf(int? pageCount) {
    final pages = pageCount == null || pageCount <= 0
        ? assumedPageCount
        : pageCount;
    return math.min(coverMm + pageMm * pages, thickestMm);
  }

  @override
  List<Object?> get props => [
    heightMm,
    widthMm,
    thicknessMm,
    sizeClass,
    source,
  ];
}
