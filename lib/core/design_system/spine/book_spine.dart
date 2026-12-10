import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:material_ui/material_ui.dart';

class BookSpine extends StatelessWidget {
  const new({
    required this.book,
    super.key,
    this.baseLength = SpineMetrics.baseLength,
  });

  final Book book;
  final double baseLength;

  static Object heroTag(String bookId) => 'book-spine/$bookId';

  static String semanticLabel(Book book) =>
      [book.title, ...book.authors].join(', ');

  @override
  Widget build(BuildContext context) {
    final radius = AppRadii.of(context).xs;
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel(book),
      child: Hero(
        tag: heroTag(book.id),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: AppElevation.of(context).low,
          ),
          child: CustomPaint(
            size: SpineMetrics.size(book, baseLength: baseLength),
            painter: BoundSpinePainter(
              cover: SpineColors.of(book),
              pageBlock: AppColors.of(context).spinePageBlock,
              radius: radius,
            ),
          ),
        ),
      ),
    );
  }
}

class BoundSpinePainter extends CustomPainter {
  const new({
    required this.cover,
    required this.pageBlock,
    required this.radius,
  });

  final Color cover;
  final Color pageBlock;
  final double radius;

  Color get headband => _shiftLightness(cover, SpineMetrics.headbandLightening);

  Color get bottomEdge =>
      _shiftLightness(cover, -SpineMetrics.bottomEdgeDarkening);

  static Color _shiftLightness(Color color, double delta) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + delta).clamp(0.0, 1.0)).toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(bounds, Radius.circular(radius)))
      ..drawRect(bounds, Paint()..color = cover)
      ..drawRect(
        Rect.fromLTWH(
          size.width * SpineMetrics.headbandStart,
          0,
          SpineMetrics.headbandWidth,
          size.height,
        ),
        Paint()..color = headband,
      )
      ..drawRect(
        Rect.fromLTWH(
          0,
          size.height - SpineMetrics.bottomEdgeHeight,
          size.width,
          SpineMetrics.bottomEdgeHeight,
        ),
        Paint()..color = bottomEdge,
      )
      ..drawRect(
        Rect.fromLTWH(
          size.width - SpineMetrics.pageBlockWidth,
          0,
          SpineMetrics.pageBlockWidth,
          size.height,
        ),
        Paint()..color = pageBlock,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(BoundSpinePainter oldDelegate) =>
      cover != oldDelegate.cover ||
      pageBlock != oldDelegate.pageBlock ||
      radius != oldDelegate.radius;
}
