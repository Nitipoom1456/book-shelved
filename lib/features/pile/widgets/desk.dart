import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_snow_cap.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/desk/desk_cubit.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/drag/grip.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/shelf/shelf_flight.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class Desk extends StatelessWidget {
  const new({super.key});

  static const emptySlotKey = Key('desk-empty-slot');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final drag = DeskDragScope.of(context);
    final reduceMotion = AppMotion.reduceMotion(context);
    final books = context.select<DeskCubit, List<Book>>(
      (cubit) => cubit.state.books,
    );
    return ListenableBuilder(
      listenable: Listenable.merge([drag.hover, drag.shake]),
      builder: (context, child) {
        final open = drag.hover.value == DeskHover.open;
        return Transform.translate(
          offset: Offset(drag.deskShakeOffset, 0),
          child: AnimatedScale(
            scale: open ? AppMotion.deskHoverScale : 1,
            duration: reduceMotion ? Duration.zero : AppMotion.deskHover,
            curve: AppMotion.standardCurve,
            child: CompositedTransformTarget(
              link: drag.deskLink,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    key: drag.deskKey,
                    duration: AppMotion.deskHover,
                    curve: AppMotion.standardCurve,
                    decoration: BoxDecoration(
                      color: colors.bgSurface,
                      borderRadius: BorderRadius.circular(
                        AppRadii.of(context).lg,
                      ),
                      boxShadow: AppElevation.of(context).mid,
                      border: Border.all(
                        color: open
                            ? colors.accentPrimary
                            : colors.accentPrimary.withValues(alpha: 0),
                        width: AppSizes.dropTargetBorder,
                      ),
                    ),
                    child: child,
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: -ChristmasSnowCap.room,
                    height: ChristmasSnowCap.room,
                    child: ChristmasSnowCap(inset: AppRadii.of(context).lg / 2),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.all(spacing.lg - AppSizes.dropTargetBorder),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing.md,
          children: [
            Row(
              spacing: spacing.sm,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.pileDeskTitle.toUpperCase(),
                      style: typography
                          .labelCapsFor(Localizations.localeOf(context))
                          .copyWith(color: colors.textSecondary),
                    ),
                  ),
                ),
                _DeskStatus(drag: drag, count: books.length),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: spacing.md,
              children: [
                for (var slot = 0; slot < deskCapacity; slot++)
                  Expanded(
                    child: KeyedSubtree(
                      key: drag.deskSlotKeys[slot],
                      child: slot < books.length
                          ? _DeskBook(book: books[slot])
                          : const _EmptySlot(key: emptySlotKey),
                    ),
                  ),
              ],
            ),
            for (
              var first = deskCapacity;
              first < books.length;
              first += deskCapacity
            )
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: spacing.md,
                children: [
                  for (var slot = 0; slot < deskCapacity; slot++)
                    Expanded(
                      child: first + slot < books.length
                          ? _DeskBook(book: books[first + slot])
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            if (books.isEmpty)
              Text(
                l10n.pileDeskEmpty,
                textAlign: TextAlign.center,
                style: typography.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DeskStatus extends StatelessWidget {
  const new({required this.drag, required this.count});

  final DeskDrag drag;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([drag.hover, drag.shake]),
      builder: (context, _) {
        final refusal = switch (drag.refusal) {
          DeskHover.full => l10n.pileDeskFull(deskCapacity),
          DeskHover.notBought => l10n.pileDeskBuyFirst,
          DeskHover.none || DeskHover.open => null,
        };
        if (refusal != null) {
          return Flexible(
            child: Semantics(
              liveRegion: true,
              child: Text(
                refusal,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.labelMedium.copyWith(
                  color: colors.stateDanger,
                ),
              ),
            ),
          );
        }
        if (count == 0) return const SizedBox.shrink();
        return Text(
          l10n.pileDeskCount(count, deskCapacity),
          style: typography.labelMedium.copyWith(color: colors.textTertiary),
        );
      },
    );
  }
}

class _DeskBook extends StatefulWidget {
  const new({required this.book});

  final Book book;

  @override
  State<_DeskBook> createState() => _DeskBookState();
}

class _DeskBookState extends State<_DeskBook> {
  final GlobalKey _cover = GlobalKey();

  Book get book => widget.book;

  Future<void> _open(BuildContext context) async {
    final box = _cover.currentContext?.findRenderObject();
    final from = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    final shelf = ShelfFlightScope.maybeOf(context);
    final left = await context.push<Book>('/book/${book.id}', extra: book);
    if (left != null && left.status == BookStatus.finished && from != null) {
      shelf?.shelve(left, from);
    }
  }

  void _openIfSought() {
    if (!mounted) return;
    final piles = context.read<PilesCubit>();
    if (piles.state.sought?.id != book.id) return;
    piles.found();
    _open(context).ignore();
  }

  @override
  Widget build(BuildContext context) => BlocListener<PilesCubit, PilesState>(
    listenWhen: (before, after) =>
        before.sought != after.sought && after.sought?.id == book.id,
    listener: (_, _) => _openIfSought(),
    child: _slot(context),
  );

  Widget _slot(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: BookSpine.semanticLabel(book),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(context).ignore(),
          child: Column(
            spacing: AppSpacing.of(context).xs,
            children: [
              KeyedSubtree(
                key: _cover,
                child: Grip(
                  book: book,
                  source: DragSource.desk,
                  onTap: () => _open(context).ignore(),
                  action: GripAction(
                    label: context.l10n.pilePutBack,
                    onInvoke: () =>
                        context.read<DeskCubit>().putBack(book.id).ignore(),
                  ),
                  child: CoverThumbnail(
                    seed: book.id,
                    width: AppSizes.deskCover,
                    coverUrl: book.coverUrl,
                    coverPath: book.coverPath,
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.of(context).labelMedium
                      .copyWith(color: AppColors.of(context).textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        painter: _DashedOutline(
          color: AppColors.of(context).borderSubtle,
          radius: AppRadii.of(context).sm,
        ),
        child: const SizedBox(
          width: AppSizes.deskCover,
          height: AppSizes.deskCover / CoverThumbnail.aspectRatio,
        ),
      ),
    );
  }
}

class _DashedOutline extends CustomPainter {
  const new({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = AppSizes.hairline / 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(inset),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hairline;
    for (final metric in outline.computeMetrics()) {
      for (
        var start = 0.0;
        start < metric.length;
        start += AppSizes.dashLength + AppSizes.dashGap
      ) {
        canvas.drawPath(
          metric.extractPath(start, start + AppSizes.dashLength),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}
