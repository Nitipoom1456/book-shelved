import 'package:book_shelved/core/data/book.dart';

enum HeightUnit { centimeters, meters }

abstract final class PileHeight {
  static const centimetersPerPage = 0.006;
  static const coverCentimeters = 0.3;
  static const assumedPageCount = 240;
  static const centimetersPerMeter = 100.0;

  static double bookCentimeters(int? pageCount) {
    final pages = pageCount == null || pageCount <= 0
        ? assumedPageCount
        : pageCount;
    return coverCentimeters + pages * centimetersPerPage;
  }

  static double centimeters(Iterable<Book> books) =>
      books.fold(0, (total, book) => total + bookCentimeters(book.pageCount));

  static HeightUnit unitFor(double centimeters) =>
      centimeters.round() < centimetersPerMeter
      ? HeightUnit.centimeters
      : HeightUnit.meters;
}
