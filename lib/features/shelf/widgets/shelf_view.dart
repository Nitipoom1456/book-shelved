import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_swipe.dart';
import 'package:book_shelved/features/shelf/shelf_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ShelfView extends StatelessWidget {
  const new({required this.onToPile, this.ringed, super.key});

  final VoidCallback onToPile;
  final ValueListenable<String?>? ringed;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ShelfCubit>().state;
    final spacing = AppSpacing.of(context);
    final margin = EdgeInsets.symmetric(horizontal: spacing.screenMargin);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: margin.copyWith(bottom: spacing.lg),
          child: Visibility.maintain(
            visible: state.loaded,
            child: _ShelfHeader(state: state),
          ),
        ),
        Expanded(
          child: switch (state) {
            ShelfState(loaded: false) => const SizedBox.shrink(),
            ShelfState(empty: true) => _EmptyShelf(onToPile: onToPile),
            _ => ListView.separated(
              padding: EdgeInsets.only(
                top: spacing.md,
                bottom: spacing.xxxl + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: state.rows.length,
              separatorBuilder: (_, _) => SizedBox(height: spacing.xxl),
              itemBuilder: (_, index) =>
                  ShelfRowView(row: state.rows[index], ringed: ringed),
            ),
          },
        ),
      ],
    );
  }
}

class _ShelfHeader extends StatelessWidget {
  const new({required this.state});

  final ShelfState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final year = '${state.firstYear}';
    return Semantics(
      container: true,
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.shelfFinishedCount(state.finishedCount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.displayTitle.copyWith(color: colors.textPrimary),
          ),
          Text(
            switch (state) {
              ShelfState(empty: true) => l10n.shelfEmptyHint,
              ShelfState(restingCount: 0) => l10n.shelfSince(year),
              _ => l10n.shelfRestingSince(state.restingCount, year),
            },
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyShelf extends StatelessWidget {
  const new({required this.onToPile});

  final VoidCallback onToPile;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.screenMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: spacing.xxxl),
          const ShelfPlank(),
          SizedBox(height: spacing.xl),
          Text(
            context.l10n.shelfEmptyBody,
            style: AppTypography.of(context).body
                .copyWith(color: colors.textPrimary),
          ),
          SizedBox(height: spacing.lg),
          OutlinedButton(
            onPressed: onToPile,
            child: Text(context.l10n.shelfToPile),
          ),
        ],
      ),
    );
  }
}

class ShelfRowView extends StatelessWidget {
  const new({required this.row, this.ringed, super.key});

  final ShelfRow row;
  final ValueListenable<String?>? ringed;

  static Size uprightSize(Book book) {
    final size = SpineMetrics.size(book) * AppSizes.shelfSpineScale;
    return Size(size.height, size.width);
  }

  static Size restingSize(Book book) =>
      SpineMetrics.size(book) * AppSizes.shelfSpineScale;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final margin = spacing.screenMargin;
    final books = [
      for (final book in row.finished) _Upright(book: book, ringed: ringed),
      for (final book in row.resting) _Resting(book: book),
    ];
    double gapBefore(int index) =>
        index == row.finished.length ? spacing.md : AppSizes.shelfSpineGap;
    final width = [
      for (final book in row.finished) uprightSize(book).width,
      for (final book in row.resting) restingSize(book).width,
      for (var i = 1; i < books.length; i++) gapBefore(i),
    ].fold<double>(0, (sum, part) => sum + part);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: margin),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    '${row.year}',
                    style: typography.bookTitle.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                if (row.finished.isNotEmpty)
                  Text(
                    l10n.shelfFinishedCount(row.finished.length),
                    style: typography.bodySecondary.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(height: spacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final room = constraints.maxWidth - margin * 2;
            final content = SizedBox(
              width: width < room ? room : width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < books.length; i++) ...[
                        if (i > 0) SizedBox(width: gapBefore(i)),
                        books[i],
                      ],
                    ],
                  ),
                  const ShelfPlank(),
                ],
              ),
            );
            if (width <= room) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                child: content,
              );
            }
            return _LongRow(margin: margin, child: content);
          },
        ),
      ],
    );
  }
}

class _LongRow extends StatefulWidget {
  const new({required this.margin, required this.child});

  final double margin;
  final Widget child;

  @override
  State<_LongRow> createState() => _LongRowState();
}

class _LongRowState extends State<_LongRow> {
  PileSwipe? _swipe;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _swipe?.drop(context);
    _swipe = PileSwipeScope.maybeOf(context)?..keep(context);
  }

  @override
  void dispose() {
    _swipe?.drop(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = widget.margin * 2;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: [
          AppColors.of(context).textPrimary,
          AppColors.of(context).textPrimary.withValues(alpha: 0),
        ],
        stops: [1 - fade / bounds.width, 1],
      ).createShader(bounds),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: widget.margin),
        child: widget.child,
      ),
    );
  }
}

class ShelfPlank extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = Radius.circular(AppRadii.of(context).xs);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(radius),
          boxShadow: AppElevation.of(context).mid,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: AppSizes.shelfPlank,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: radius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.shelfWoodTop,
                    colors.shelfWoodMid,
                    colors.shelfWoodBottom,
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
            Container(
              height: AppSizes.shelfPlankEdge,
              decoration: BoxDecoration(
                color: colors.shelfWoodEdge,
                borderRadius: BorderRadius.vertical(bottom: radius),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfBook extends StatelessWidget {
  const new({
    required this.book,
    required this.size,
    this.upright = false,
    this.tag,
  });

  final Book book;
  final Size size;
  final bool upright;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    final spine = FittedBox(
      fit: BoxFit.fill,
      child: HeroMode(enabled: false, child: BookSpine(book: book)),
    );
    return Semantics(
      container: true,
      button: true,
      label: [BookSpine.semanticLabel(book), ?tag].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/book/${book.id}', extra: book),
        child: SizedBox.fromSize(
          size: size,
          child: upright ? RotatedBox(quarterTurns: 3, child: spine) : spine,
        ),
      ),
    );
  }
}

class _Upright extends StatelessWidget {
  const new({required this.book, this.ringed});

  final Book book;
  final ValueListenable<String?>? ringed;

  @override
  Widget build(BuildContext context) {
    final spine = _ShelfBook(
      book: book,
      size: ShelfRowView.uprightSize(book),
      upright: true,
    );
    final ringed = this.ringed;
    if (ringed == null || AppMotion.reduceMotion(context)) return spine;
    return ValueListenableBuilder<String?>(
      valueListenable: ringed,
      builder: (_, id, child) => id == book.id
          ? _LandingRing(key: ValueKey(id), child: child!)
          : child!,
      child: spine,
    );
  }
}

class _LandingRing extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<_LandingRing> createState() => _LandingRingState();
}

class _LandingRingState extends State<_LandingRing>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: AppMotion.shelfRing,
  )..forward();

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          left: -spacing.xs,
          top: -spacing.xs,
          right: -spacing.xs,
          bottom: -spacing.xs,
          child: IgnorePointer(
            child: FadeTransition(
              opacity: ReverseAnimation(_fade),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: colors.accentPickle,
                    width: AppSizes.selectedRing,
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.of(context).sm),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Resting extends StatelessWidget {
  const new({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: GlassSurface(
            borderRadius: BorderRadius.circular(AppRadii.of(context).full),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.xs,
              ),
              child: Text(
                context.l10n.shelfResting,
                style: AppTypography.of(context).labelMedium
                    .copyWith(color: colors.textPrimary),
              ),
            ),
          ),
        ),
        SizedBox(height: spacing.xs),
        _ShelfBook(
          book: book,
          size: ShelfRowView.restingSize(book),
          tag: context.l10n.shelfResting,
        ),
      ],
    );
  }
}
