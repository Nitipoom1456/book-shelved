import 'package:material_ui/material_ui.dart';

typedef MarkBook = ({RRect body, RRect pages});

abstract final class BrandMark {
  static const viewBox = 120.0;
  static const bodyRadius = 2.4;
  static const pagesRadius = 1.6;
  static const _shift = Offset(-6, -0.25);

  static const List<({Rect body, Rect pages})> _books = [
    (
      body: Rect.fromLTWH(25, 30.5, 59.6, 13),
      pages: Rect.fromLTWH(86, 31.3, 7, 11.4),
    ),
    (
      body: Rect.fromLTWH(38, 46, 63.6, 13),
      pages: Rect.fromLTWH(103, 46.8, 7, 11.4),
    ),
    (
      body: Rect.fromLTWH(27, 61.5, 57.6, 13),
      pages: Rect.fromLTWH(86, 62.3, 7, 11.4),
    ),
    (
      body: Rect.fromLTWH(22, 77, 65.6, 13),
      pages: Rect.fromLTWH(89, 77.8, 7, 11.4),
    ),
  ];

  static int get bookCount => _books.length;

  static List<MarkBook> booksIn(Rect box) {
    final scale = box.shortestSide / viewBox;
    final origin = box.center - const Offset(viewBox, viewBox) * scale / 2;
    Rect place(Rect rect) {
      final shifted = rect.shift(_shift);
      return Rect.fromLTWH(
        origin.dx + shifted.left * scale,
        origin.dy + shifted.top * scale,
        shifted.width * scale,
        shifted.height * scale,
      );
    }

    return [
      for (final book in _books)
        (
          body: RRect.fromRectAndRadius(
            place(book.body),
            Radius.circular(bodyRadius * scale),
          ),
          pages: RRect.fromRectAndRadius(
            place(book.pages),
            Radius.circular(pagesRadius * scale),
          ),
        ),
    ];
  }
}

class BrandMarkPainter extends CustomPainter {
  const new({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final book in BrandMark.booksIn(Offset.zero & size)) {
      canvas
        ..drawRRect(book.body, paint)
        ..drawRRect(book.pages, paint);
    }
  }

  @override
  bool shouldRepaint(BrandMarkPainter oldDelegate) =>
      color != oldDelegate.color;
}
