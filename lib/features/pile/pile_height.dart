import 'package:book_shelved/core/data/book.dart';

enum HeightUnit { centimeters, meters }

abstract final class PileHeight {
  static const millimetersPerCentimeter = 10.0;
  static const centimetersPerMeter = 100.0;

  static double centimeters(Iterable<Book> books) =>
      books.fold<double>(0, (total, book) => total + book.size.thicknessMm) /
      millimetersPerCentimeter;

  static HeightUnit unitFor(double centimeters) =>
      centimeters.round() < centimetersPerMeter
      ? HeightUnit.centimeters
      : HeightUnit.meters;
}
