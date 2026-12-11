import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/spine_aging.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:material_ui/material_ui.dart';

class BookSpine extends StatelessWidget {
  const new({
    required this.book,
    super.key,
    this.baseLength = SpineMetrics.baseLength,
    this.age = 0,
  });

  static const dustSalt = 0xd057;

  final Book book;
  final double baseLength;
  final double age;

  static Object heroTag(String bookId) => 'book-spine/$bookId';

  static String semanticLabel(Book book) =>
      [book.title, ...book.authors].join(', ');

  static BoundSpinePainter painterFor(
    BuildContext context,
    Book book, {
    double age = 0,
  }) {
    final colors = AppColors.of(context);
    return BoundSpinePainter(
      cover: SpineColors.of(book),
      pageBlock: colors.spinePageBlock,
      radius: AppRadii.of(context).xs,
      age: age,
      pageAged: colors.spinePageAged,
      dust: colors.spineDust,
      dustSeed: StableSeed.hash(book.id, salt: dustSalt),
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = AppRadii.of(context).xs;
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel(book),
      child: Hero(
        tag: heroTag(book.id),
        transitionOnUserGestures: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: AppElevation.of(context).low,
          ),
          child: CustomPaint(
            size: SpineMetrics.size(book, baseLength: baseLength),
            painter: painterFor(context, book, age: age),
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
    this.age = 0,
    this.pageAged,
    this.dust,
    this.dustSeed = 0,
  });

  final Color cover;
  final Color pageBlock;
  final double radius;
  final double age;
  final Color? pageAged;
  final Color? dust;
  final int dustSeed;

  Color get fadedCover =>
      Color.lerp(cover, pageBlock, SpineAging.maxFade * age)!;

  Color get headband =>
      _shiftLightness(fadedCover, SpineMetrics.headbandLightening);

  Color get bottomEdge =>
      _shiftLightness(fadedCover, -SpineMetrics.bottomEdgeDarkening);

  Color get agedPageBlock => switch (pageAged) {
    final aged? => Color.lerp(pageBlock, aged, age)!,
    null => pageBlock,
  };

  int get dustSpecks => dust == null
      ? 0
      : (SpineAging.maxDustSpecks * age).round().clamp(
          0,
          SpineAging.maxDustSpecks,
        );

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
      ..drawRect(bounds, Paint()..color = fadedCover)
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
        Paint()..color = agedPageBlock,
      );
    paintDust(canvas, size);
    canvas.restore();
  }

  void paintDust(Canvas canvas, Size size) {
    final dust = this.dust;
    final specks = dustSpecks;
    if (dust == null || specks == 0) return;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, SpineAging.dustFilmHeight),
      Paint()
        ..color = dust.withValues(
          alpha: dust.a * SpineAging.dustFilmOpacity * age,
        ),
    );
    final paint = Paint()..color = dust;
    for (final speck in SpineAging.dust(dustSeed, size).take(specks)) {
      canvas.drawCircle(speck.center, speck.radius, paint);
    }
  }

  @override
  bool shouldRepaint(BoundSpinePainter oldDelegate) =>
      cover != oldDelegate.cover ||
      pageBlock != oldDelegate.pageBlock ||
      radius != oldDelegate.radius ||
      age != oldDelegate.age ||
      pageAged != oldDelegate.pageAged ||
      dust != oldDelegate.dust ||
      dustSeed != oldDelegate.dustSeed;
}
