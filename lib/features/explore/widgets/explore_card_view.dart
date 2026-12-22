import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/covers/cover_image.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_labels.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ExploreCardFrame extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadii.of(context).xl);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: radius,
        boxShadow: AppElevation.of(context).high,
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}

class ExploreCardView extends StatelessWidget {
  const new({required this.card, this.stamp, this.haveGoesTo, super.key});

  static const _textLimit = 0.55;

  final ExploreCard card;
  final SwipeDirection? stamp;
  final String? haveGoesTo;

  @override
  Widget build(BuildContext context) {
    final book = card.preview;
    return ExploreCardFrame(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > box.maxHeight;
          final cover = Expanded(
            child: _CoverArea(
              key: GlobalObjectKey(card),
              book: book,
              stamp: stamp,
              haveGoesTo: haveGoesTo,
            ),
          );
          final text = _CardText(card: card);
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cover,
                    Expanded(child: _Shrink(child: text)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cover,
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: box.maxHeight * _textLimit,
                      ),
                      child: _Shrink(child: text),
                    ),
                  ],
                );
        },
      ),
    );
  }
}

class _Shrink extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    child: child,
  );
}

class _CardText extends StatelessWidget {
  const new({required this.card});

  static const _titleLines = 2;
  static const _reasonLines = 2;

  final ExploreCard card;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.xl,
        spacing.lg,
        spacing.xl,
        spacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: spacing.xs,
        children: [
          Text(
            card.book.title,
            maxLines: _titleLines,
            overflow: TextOverflow.ellipsis,
            style: typography.bookTitle.copyWith(color: colors.textPrimary),
          ),
          if (card.book.authors.isNotEmpty)
            Text(
              card.book.authors.join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.bodySecondary.copyWith(
                color: colors.textSecondary,
              ),
            ),
          Padding(
            padding: EdgeInsets.only(top: spacing.xs),
            child: Row(
              spacing: spacing.sm,
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  size: AppSizes.exploreReasonIcon,
                  color: colors.textSecondary,
                ),
                Expanded(
                  child: Text(
                    card.reason.label(context.l10n),
                    maxLines: _reasonLines,
                    overflow: TextOverflow.ellipsis,
                    style: typography.labelMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverArea extends StatefulWidget {
  const new({
    required this.book,
    required this.stamp,
    required this.haveGoesTo,
    super.key,
  });

  final Book book;
  final SwipeDirection? stamp;
  final String? haveGoesTo;

  @override
  State<_CoverArea> createState() => _CoverAreaState();
}

class _CoverAreaState extends State<_CoverArea> {
  Color? _coverColor;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _readCover().ignore();
  }

  Future<void> _readCover() async {
    final cover = coverImage(
      context,
      width: AppSizes.exploreCoverMax,
      coverUrl: widget.book.coverUrl,
    );
    if (cover == null) return;
    final argb = await context.read<SpineColorService>().extractDominantColor(
      cover,
    );
    if (argb == null || !mounted) return;
    setState(() => _coverColor = Color(argb));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final tint =
        _coverColor ??
        (widget.book.coverUrl == null
            ? SpineColors.of(widget.book)
            : colors.borderSubtle);
    return ColoredBox(
      color: Color.alphaBlend(
        tint.withValues(alpha: GlassSurface.tintOpacity),
        colors.bgSurface,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: EdgeInsets.all(spacing.xl),
            child: LayoutBuilder(
              builder: (context, box) => Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      AppRadii.of(context).md,
                    ),
                    boxShadow: AppElevation.of(context).mid,
                  ),
                  child: BookCover(
                    book: widget.book,
                    width: math.min(
                      AppSizes.exploreCoverMax,
                      math.min(
                        box.maxWidth,
                        box.maxHeight * CoverThumbnail.aspectRatio,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.stamp case final stamp?)
            Padding(
              padding: EdgeInsets.all(spacing.lg),
              child: Align(
                alignment: switch (stamp) {
                  SwipeDirection.want => Alignment.topLeft,
                  SwipeDirection.skip => Alignment.topRight,
                  SwipeDirection.have => Alignment.bottomCenter,
                },
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _Stamp(
                    direction: stamp,
                    goesTo: stamp == SwipeDirection.have
                        ? widget.haveGoesTo
                        : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const new({required this.direction, this.goesTo});

  final SwipeDirection direction;
  final String? goesTo;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final ink = switch (direction) {
      SwipeDirection.want => colors.accentPickle,
      SwipeDirection.skip => colors.stateDanger,
      SwipeDirection.have => colors.textPrimary,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.of(context).sm),
        border: Border.all(color: ink, width: AppSizes.exploreStampBorder),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.lg,
          vertical: spacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              direction.label(context.l10n),
              style: typography.bookTitle.copyWith(color: ink),
            ),
            if (goesTo case final goesTo?)
              Text(
                goesTo,
                style: typography.labelMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
