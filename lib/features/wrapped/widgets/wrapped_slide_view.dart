import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/widgets/book_facts.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

typedef WrappedGround = ({Color ground, Color ink});

WrappedGround wrappedGround(WrappedSlide? slide, AppColors colors) =>
    switch (slide) {
      StillInPileSlide() || TopAuthorSlide() => (
        ground: colors.accentPrimary,
        ink: colors.textOnAccent,
      ),
      MoneyInPileSlide() || PileHeightSlide() => (
        ground: colors.accentPickle,
        ink: colors.textOnAccent,
      ),
      LongestReadSlide() ||
      GaveUpSlide() ||
      null => (ground: colors.bgSurface, ink: colors.textPrimary),
      PriciestSlide() || LongestInPileSlide() || FinishedVsAddedSlide() => (
        ground: colors.bgCanvas,
        ink: colors.textPrimary,
      ),
    };

class WrappedEntrance extends InheritedWidget {
  const new({
    required this.animation,
    required this.reduced,
    required super.child,
    super.key,
  });

  static const maxLines = 8;

  static Duration get duration =>
      AppMotion.wrappedCount +
      AppMotion.wrappedLineStagger * maxLines +
      AppMotion.wrappedLineFade;

  final Animation<double> animation;
  final bool reduced;

  static WrappedEntrance? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WrappedEntrance>();

  static double _at(Duration moment) =>
      moment.inMicroseconds / duration.inMicroseconds;

  static Interval get count => Interval(
    0,
    _at(AppMotion.wrappedCount),
    curve: AppMotion.wrappedCountCurve,
  );

  static Interval line(int index) {
    final begin =
        AppMotion.wrappedCount +
        AppMotion.wrappedLineStagger * index.clamp(0, maxLines - 1);
    return Interval(
      _at(begin),
      _at(begin + AppMotion.wrappedLineFade),
      curve: AppMotion.wrappedLineCurve,
    );
  }

  @override
  bool updateShouldNotify(WrappedEntrance oldWidget) =>
      animation != oldWidget.animation || reduced != oldWidget.reduced;
}

class WrappedBackdrop extends StatelessWidget {
  const new({required this.ground, required this.coverColors, super.key});

  final Color ground;
  final List<int> coverColors;

  @override
  Widget build(BuildContext context) {
    final opacity = Theme.of(context).brightness == Brightness.light
        ? AppColors.wrappedWashLight
        : AppColors.wrappedWashDark;
    return ColoredBox(
      color: ground,
      child: coverColors.isEmpty
          ? const SizedBox.expand()
          : RepaintBoundary(
              child: CustomPaint(
                painter: _WashPainter(
                  colors: [for (final argb in coverColors) Color(argb)],
                  opacity: opacity,
                ),
                child: const SizedBox.expand(),
              ),
            ),
    );
  }
}

class _WashPainter extends CustomPainter {
  const new({required this.colors, required this.opacity});

  static const spots = [
    Alignment(-0.7, -0.6),
    Alignment(0.8, -0.2),
    Alignment(-0.6, 0.6),
    Alignment(0.7, 0.85),
  ];
  static const radiusFactor = 0.6;

  final List<Color> colors;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * radiusFactor;
    for (final (index, color) in colors.indexed) {
      final center = spots[index % spots.length].withinRect(Offset.zero & size);
      final circle = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ).createShader(circle),
      );
    }
  }

  @override
  bool shouldRepaint(_WashPainter oldDelegate) =>
      oldDelegate.opacity != opacity || !listEquals(oldDelegate.colors, colors);
}

class WrappedFit extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(width: constraints.maxWidth, child: child),
      ),
    );
  }
}

class WrappedSlideBody extends StatelessWidget {
  const new({required this.slide, required this.ink, super.key});

  final WrappedSlide slide;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final tag = locale.toLanguageTag();
    final typography = AppTypography.of(context);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final display = typography.displayTitle.copyWith(color: ink);
    final whole = NumberFormat.decimalPattern(tag);
    final month = DateFormat.yMMMM(tag);
    final day = DateFormat.yMMMd(tag);
    String count(BuildContext _, double value) => whole.format(value.round());
    String money(BuildContext _, double value) => BookFacts.price(value, tag);
    String height(BuildContext _, double value) =>
        switch (PileHeight.unitFor(value)) {
          HeightUnit.centimeters => l10n.wrappedHeightCentimeters(
            whole.format(value.round()),
          ),
          HeightUnit.meters => l10n.wrappedHeightMeters(
            NumberFormat.decimalPatternDigits(
              locale: tag,
              decimalDigits: 1,
            ).format(value / PileHeight.centimetersPerMeter),
          ),
        };
    var lines = 0;

    Widget title(String text) =>
        Semantics(header: true, child: Text(text, style: display));
    Widget line(String text, {int? maxLines}) => _Rise(
      index: lines++,
      child: Text(
        text,
        style: display,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      ),
    );
    Widget rise(Widget child) => _Rise(index: lines++, child: child);
    Widget number(
      double value,
      String Function(BuildContext, double) format, {
      Color? color,
    }) => _StoryNumber(
      value: value,
      format: format,
      style: typography.storyFor(locale).copyWith(color: color ?? ink),
    );
    Widget note(List<String> texts) =>
        rise(_Note(texts: texts, tint: wrappedGround(slide, colors).ground));

    final children = switch (slide) {
      StillInPileSlide(:final books, :final pages, :final oldest) => [
        title(l10n.wrappedPileTitle),
        number(books.toDouble(), count),
        line(l10n.wrappedPileBooks(books)),
        if (pages > 0) line(l10n.wrappedPilePages(pages, whole.format(pages))),
        rise(_Spines(books: oldest)),
      ],
      MoneyInPileSlide(:final baht, :final paidBooks, :final oldestReceipt) => [
        title(l10n.wrappedMoneyTitle),
        number(baht, money),
        line(l10n.wrappedMoneyBody),
        line(l10n.wrappedMoneyBooks(paidBooks)),
        if (oldestReceipt case final receipt?)
          line(l10n.wrappedMoneyReceipt(month.format(receipt.toLocal()))),
      ],
      PriciestSlide(:final book, :final daysInPile) => [
        title(l10n.wrappedPriciestTitle),
        BookCover(book: book, width: AppSizes.wrappedCover),
        number(book.pricePaid ?? 0, money),
        line(
          l10n.wrappedPriciestBought(
            book.title,
            day.format(book.purchasedAt!.toLocal()),
          ),
          maxLines: 3,
        ),
        line(switch (book.status) {
          BookStatus.dong ||
          BookStatus.wish => l10n.wrappedPriciestWaiting(daysInPile),
          BookStatus.reading => l10n.wrappedPriciestReading,
          BookStatus.finished => switch (book.finishedAt) {
            final finished? => l10n.wrappedPriciestFinished(
              day.format(finished.toLocal()),
            ),
            null => l10n.wrappedPriciestReading,
          },
          BookStatus.dnf => l10n.wrappedPriciestGaveUp,
        }),
      ],
      LongestReadSlide(
        :final book,
        :final days,
        :final pagesPerDay,
        :final startedAt,
        :final finishedAt,
      ) =>
        [
          title(l10n.wrappedLongestReadTitle),
          number(days.toDouble(), count),
          line(l10n.wrappedDaysFor(days, book.title), maxLines: 3),
          if ((book.pageCount, pagesPerDay) case (final pages?, final perDay?))
            line(
              days == 1
                  ? l10n.wrappedPagesOneDay(whole.format(pages))
                  : l10n.wrappedPagesPerDay(
                      whole.format(pages),
                      whole.format(days),
                      whole.format(perDay.round()),
                    ),
            ),
          note([
            l10n.wrappedStarted(day.format(startedAt.toLocal())),
            l10n.wrappedFinished(day.format(finishedAt.toLocal())),
          ]),
        ],
      LongestInPileSlide(:final book, :final days) => [
        title(l10n.wrappedLongestPileTitle),
        number(days.toDouble(), count),
        line(l10n.wrappedDaysFor(days, book.title), maxLines: 3),
        line(switch (book.purchasedAt) {
          final bought? => l10n.wrappedBoughtIn(month.format(bought.toLocal())),
          null => l10n.wrappedAddedIn(month.format(book.addedAt.toLocal())),
        }),
      ],
      TopAuthorSlide(:final authors, :final books) when authors.length > 2 => [
        title(l10n.wrappedAuthorsTitle),
        number(authors.length.toDouble(), count),
        line(l10n.wrappedAuthorsTied(books)),
      ],
      TopAuthorSlide(:final authors, :final books) => [
        title(l10n.wrappedAuthorTitle),
        Text(
          switch (authors) {
            [final first, final second] => l10n.wrappedPair(first, second),
            _ => authors.first,
          },
          style: display,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        number(books.toDouble(), count),
        line(
          authors.length == 2
              ? l10n.wrappedAuthorPairBooks(books)
              : l10n.wrappedAuthorBooks(books),
        ),
      ],
      GaveUpSlide(:final titles) => [
        title(l10n.wrappedGaveUpTitle),
        number(titles.length.toDouble(), count),
        line(l10n.wrappedGaveUpBooks(titles.length)),
        line(l10n.wrappedGaveUpLine),
        note(titles.take(_Note.maxTitles).toList()),
      ],
      PileHeightSlide(:final centimeters, :final comparison) => [
        title(l10n.wrappedHeightTitle),
        number(centimeters, height),
        line(_comparisonLine(l10n, centimeters, comparison)),
        rise(_HeightChart(centimeters: centimeters, ink: ink)),
      ],
      FinishedVsAddedSlide(:final finished, :final added) => [
        title(l10n.wrappedYearTitle),
        number(finished.toDouble(), count, color: colors.accentPickle),
        line(l10n.wrappedFinishedLabel),
        number(added.toDouble(), count, color: colors.accentPrimary),
        line(l10n.wrappedAddedLabel),
        line(switch (added - finished) {
          0 => l10n.wrappedEven,
          final grew when grew > 0 => l10n.wrappedGrew(grew),
          final shrank => l10n.wrappedShrank(-shrank),
        }),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing.md,
      children: children,
    );
  }

  static String _comparisonLine(
    AppLocalizations l10n,
    double centimeters,
    HeightComparison comparison,
  ) {
    if (centimeters / HeightComparison.cat.centimeters < belowCat) {
      return l10n.wrappedHeightBelowCat;
    }
    final giraffes = centimeters / HeightComparison.giraffe.centimeters;
    if (giraffes >= manyGiraffes) {
      return l10n.wrappedHeightGiraffes(giraffes.round());
    }
    return switch (comparison) {
      HeightComparison.cat => l10n.wrappedHeightCat,
      HeightComparison.you => l10n.wrappedHeightYou,
      HeightComparison.door => l10n.wrappedHeightDoor,
      HeightComparison.giraffe => l10n.wrappedHeightGiraffe,
    };
  }

  static const belowCat = 0.75;
  static const manyGiraffes = 1.5;
}

class _Rise extends StatelessWidget {
  const new({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final entrance = WrappedEntrance.maybeOf(context);
    if (entrance == null) return child;
    if (entrance.reduced) {
      return FadeTransition(opacity: entrance.animation, child: child);
    }
    final shown = entrance.animation.drive(
      CurveTween(curve: WrappedEntrance.line(index)),
    );
    return FadeTransition(
      opacity: shown,
      child: AnimatedBuilder(
        animation: shown,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, AppMotion.wrappedLineRise * (1 - shown.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

class _StoryNumber extends StatelessWidget {
  const new({required this.value, required this.format, required this.style});

  final double value;
  final String Function(BuildContext, double) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final entrance = WrappedEntrance.maybeOf(context);
    Widget text(double shown) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(format(context, shown), style: style, maxLines: 1),
    );
    final Widget counted;
    if (entrance == null) {
      counted = text(value);
    } else if (entrance.reduced) {
      counted = FadeTransition(opacity: entrance.animation, child: text(value));
    } else {
      final progress = entrance.animation.drive(
        CurveTween(curve: WrappedEntrance.count),
      );
      counted = AnimatedBuilder(
        animation: progress,
        builder: (context, _) => text(value * progress.value),
      );
    }
    return Semantics(
      label: format(context, value),
      excludeSemantics: true,
      child: counted,
    );
  }
}

class _Note extends StatelessWidget {
  const new({required this.texts, required this.tint});

  static const maxTitles = 3;

  final List<String> texts;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final style = AppTypography.of(context).body
        .copyWith(color: AppColors.of(context).textPrimary);
    return GlassSurface(
      tint: tint,
      borderRadius: BorderRadius.circular(AppRadii.of(context).lg),
      child: Padding(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: spacing.xs,
          children: [
            for (final text in texts)
              Text(
                text,
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}

class _Spines extends StatelessWidget {
  const new({required this.books});

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.of(context).xs);
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final book in books.reversed)
            Container(
              width:
                  AppSizes.wrappedSpineLength *
                  SpineMetrics.lengthFactor(book.id),
              height:
                  SpineMetrics.thickness(book.pageCount) *
                  AppSizes.wrappedSpineLength /
                  SpineMetrics.baseLength,
              decoration: BoxDecoration(
                color: SpineColors.of(book),
                borderRadius: radius,
              ),
            ),
        ],
      ),
    );
  }
}

class _HeightChart extends StatelessWidget {
  const new({required this.centimeters, required this.ink});

  final double centimeters;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final radius = BorderRadius.vertical(
      top: Radius.circular(AppRadii.of(context).sm),
    );
    final label = AppTypography.of(context).labelMedium.copyWith(color: ink);
    final comparison = HeightComparison.nearest(centimeters);
    final bars = [
      (l10n.wrappedHeightYourPile, centimeters, true),
      (_label(l10n, comparison), comparison.centimeters, false),
      if (comparison != HeightComparison.you)
        (l10n.wrappedHeightYouLabel, HeightComparison.you.centimeters, false),
    ];
    final tallest = bars.map((bar) => bar.$2).reduce((a, b) => a > b ? a : b);
    return ExcludeSemantics(
      child: SizedBox(
        height: AppSizes.wrappedHeightChart,
        child: Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: spacing.lg,
                children: [
                  for (final (_, height, mine) in bars)
                    Expanded(
                      child: FractionallySizedBox(
                        heightFactor: height / tallest,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: mine
                                ? ink
                                : ink.withValues(alpha: AppColors.wrappedTrack),
                            borderRadius: radius,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(height: AppSizes.hairline, color: ink),
            SizedBox(height: spacing.xs),
            Row(
              spacing: spacing.lg,
              children: [
                for (final (name, _, _) in bars)
                  Expanded(
                    child: Text(
                      name,
                      style: label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _label(AppLocalizations l10n, HeightComparison comparison) =>
      switch (comparison) {
        HeightComparison.cat => l10n.wrappedHeightCatLabel,
        HeightComparison.you => l10n.wrappedHeightYouLabel,
        HeightComparison.door => l10n.wrappedHeightDoorLabel,
        HeightComparison.giraffe => l10n.wrappedHeightGiraffeLabel,
      };
}

class WrappedShareCard extends StatelessWidget {
  const new({
    required this.slide,
    required this.year,
    required this.coverColors,
    super.key,
  });

  final WrappedSlide slide;
  final int year;
  final List<int> coverColors;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final (:ground, :ink) = wrappedGround(slide, AppColors.of(context));
    return SizedBox(
      width: AppSizes.wrappedShareWidth,
      height: AppSizes.wrappedShareHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: WrappedBackdrop(ground: ground, coverColors: coverColors),
          ),
          Padding(
            padding: EdgeInsets.all(spacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: spacing.lg,
              children: [
                Expanded(
                  child: WrappedFit(
                    child: WrappedSlideBody(slide: slide, ink: ink),
                  ),
                ),
                Text(
                  context.l10n.wrappedShareFooter('$year'),
                  style: AppTypography.of(context).labelMedium
                      .copyWith(color: ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
