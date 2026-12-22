import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

class MoveInStage extends StatelessWidget {
  const new({required this.books, required this.progress, super.key});

  static const mostBooks = 5;

  final List<Book> books;
  final double progress;

  static double flightOf(int index, int count, double progress) {
    const span = AppMotion.moveInBookSpan;
    final start = count < 2 ? 0.0 : index / (count - 1) * (1 - span);
    return ((progress - start) / span).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final still = AppMotion.reduceMotion(context);
    final done = progress >= 1;
    final shown = books.take(mostBooks).toList();
    final spines = <Widget>[];
    var bottom = 0.0;
    for (final (index, book) in shown.indexed.toList().reversed) {
      final size = SpineMetrics.size(book, baseLength: AppSizes.moveInSpine);
      spines.add(
        Positioned(
          bottom: bottom,
          child: _Spine(
            book: book,
            size: size,
            flight: flightOf(index, shown.length, progress),
            height:
                AppSizes.moveInStage -
                bottom -
                (size.height + AppSizes.moveInCloud) / 2,
            still: still,
          ),
        ),
      );
      bottom += size.height;
    }
    return ExcludeSemantics(
      child: SizedBox(
        height: AppSizes.moveInStage,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            ...spines,
            AnimatedAlign(
              alignment: done ? Alignment.center : Alignment.topCenter,
              duration: still ? Duration.zero : AppMotion.emphasized,
              curve: AppMotion.emphasizedCurve,
              child: Icon(
                done ? Icons.cloud_done_rounded : Icons.cloud_rounded,
                size: AppSizes.moveInCloud,
                color: colors.accentPickle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Spine extends StatelessWidget {
  const new({
    required this.book,
    required this.size,
    required this.flight,
    required this.height,
    required this.still,
  });

  final Book book;
  final Size size;
  final double flight;
  final double height;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final side = StableSeed.unit(book.id) * 2 - 1;
    final eased = still ? 0.0 : AppMotion.moveInCurve.transform(flight);
    final fade = Interval(still ? 0 : AppMotion.moveInFadeFrom, 1);
    return Transform.translate(
      offset: Offset(
        side * AppMotion.moveInRestOffset * (1 - eased),
        -height * eased,
      ),
      child: Transform.rotate(
        angle:
            side *
            math.sin(math.pi * eased) *
            AppMotion.moveInTiltDegrees *
            math.pi /
            180,
        child: Transform.scale(
          scale: 1 + (AppMotion.moveInScale - 1) * eased,
          child: Opacity(
            opacity: 1 - fade.transform(flight),
            child: CustomPaint(
              size: size,
              painter: BookSpine.painterFor(context, book, ghost: 0),
            ),
          ),
        ),
      ),
    );
  }
}
