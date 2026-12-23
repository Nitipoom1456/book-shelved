import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_finish_scope.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:material_ui/material_ui.dart';

class SpineCoverShuttle extends StatelessWidget {
  const new({
    required this.book,
    required this.animation,
    required this.spineSize,
    required this.coverSize,
    this.age = 0,
    super.key,
  });

  static const _coverFade = Interval(
    AppMotion.heroCoverFadeStart,
    AppMotion.heroCoverFadeEnd,
  );
  static const _ageFade = Interval(0, AppMotion.heroCoverFadeEnd);

  final Book book;
  final Animation<double> animation;
  final Size spineSize;
  final Size coverSize;
  final double age;

  static HeroFlightShuttleBuilder builder({
    required Book book,
    double age = 0,
  }) => (flightContext, animation, direction, fromContext, toContext) {
    final (spine, cover) = switch (direction) {
      HeroFlightDirection.push => (fromContext, toContext),
      HeroFlightDirection.pop => (toContext, fromContext),
    };
    return SpineCoverShuttle(
      book: book,
      animation: animation,
      spineSize: _sizeOf(spine),
      coverSize: _sizeOf(cover),
      age: age,
    );
  };

  static Size _sizeOf(BuildContext context) =>
      (context.findRenderObject()! as RenderBox).size;

  @override
  Widget build(BuildContext context) {
    final radii = AppRadii.of(context);
    final colors = AppColors.of(context);
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = animation.value.clamp(0.0, 1.0);
          final width = lerpDouble(spineSize.height, coverSize.width, t)!;
          final height = lerpDouble(spineSize.width, coverSize.height, t)!;
          return OverflowBox(
            minWidth: 0,
            minHeight: 0,
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: Transform.rotate(
              angle: -math.pi / 2 * (1 - t),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  lerpDouble(radii.xs, radii.md, t)!,
                ),
                child: SizedBox(
                  width: width,
                  height: height,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RotatedBox(
                        quarterTurns: 1,
                        child: CustomPaint(
                          painter: BoundSpinePainter(
                            cover: SpineColors.of(book),
                            pageBlock: colors.spinePageBlock,
                            radius: 0,
                            age: age * (1 - _ageFade.transform(t)),
                            pageAged: colors.spinePageAged,
                            edge: colors.borderCover,
                            dust: colors.spineDust,
                            dustSeed: StableSeed.hash(
                              book.id,
                              salt: BookSpine.dustSalt,
                            ),
                            photo: SpinePhotoScope.of(context, book),
                            finish: SpineFinishScope.of(context, book),
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: _coverFade.transform(t),
                        child: FittedBox(
                          fit: BoxFit.fill,
                          child: BookCover(book: book, width: coverSize.width),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
