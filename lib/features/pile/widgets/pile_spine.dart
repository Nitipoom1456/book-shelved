import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/desk/desk_cubit.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/drag/grip.dart';
import 'package:book_shelved/features/pile/flight/pile_flight.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:book_shelved/features/pile/pile_turn.dart';
import 'package:book_shelved/features/pile/widgets/found_ring.dart';
import 'package:book_shelved/features/pile/widgets/turned.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileSpine extends StatefulWidget {
  const new({
    required this.book,
    required this.baseLength,
    super.key,
    this.pose,
    this.age = 0,
    this.sway,
    this.turn,
    this.row = 0,
    this.count = 1,
    this.focus,
    this.onTap,
    this.liftable = true,
    this.decor,
    this.detailed = true,
  });

  final Book book;
  final double baseLength;
  final SpineRestPose? pose;
  final double age;
  final PileSway? sway;
  final PileTurn? turn;
  final int row;
  final int count;
  final ValueListenable<Book?>? focus;
  final VoidCallback? onTap;
  final bool liftable;
  final Widget? decor;
  final bool detailed;

  @override
  State<PileSpine> createState() => _PileSpineState();
}

class _PileSpineState extends State<PileSpine> {
  @override
  void initState() {
    super.initState();
    context.read<PileCubit>().spineShown(widget.book);
  }

  @override
  void didUpdateWidget(PileSpine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book != widget.book) {
      context.read<PileCubit>().spineShown(widget.book);
    }
  }

  Future<void> _startReading() async {
    final drag = DeskDragScope.of(context);
    final reduceMotion = AppMotion.reduceMotion(context);
    final result = await context.read<DeskCubit>().startReading(widget.book);
    switch (result) {
      case DeskMove.deskFull:
        drag.rejectDesk(reduceMotion: reduceMotion);
      case DeskMove.notBought:
        drag.rejectDesk(reduceMotion: reduceMotion, why: DeskHover.notBought);
      case DeskMove.moved || DeskMove.failed:
        break;
    }
  }

  Future<void> _openDetail() async {
    final book = widget.book;
    final piles = context.read<PilesCubit?>();
    final bought = await context.push<Book>('/book/${book.id}', extra: book);
    if (bought != null && piles != null && !piles.isClosed) {
      piles.arrive(bought, bought: true);
    }
  }

  void _precacheCover(PointerDownEvent event) => CoverThumbnail.precache(
    context,
    width: AppSizes.coverDetail,
    coverUrl: widget.book.coverUrl,
    coverPath: widget.book.coverPath,
  ).ignore();

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final rest = widget.pose ?? SpineRestPose.of(book.id);
    final onTap = widget.onTap ?? _openDetail;
    final decor = widget.decor;
    final bare = BookSpine(
      book: book,
      baseLength: widget.baseLength,
      age: widget.age,
      detailed: widget.detailed,
    );
    final ringed = context.select<PileCubit, bool>(
      (cubit) => cubit.state.ringed == book.id,
    );
    final face = Stack(
      clipBehavior: Clip.none,
      children: [
        bare,
        if (decor != null) Positioned.fill(child: decor),
        if (ringed) FoundRing(onFaded: context.read<PileCubit>().ringFaded),
      ],
    );
    final spine = Listener(
      onPointerDown: _precacheCover,
      child: RepaintBoundary(
        child: FlightHidden(
          bookId: book.id,
          child: MergeSemantics(
            child: Semantics(
              button: true,
              child: widget.liftable
                  ? Grip(
                      book: book,
                      source: DragSource.pile,
                      rotation: rest.rotation,
                      onTap: onTap,
                      action: book.status == BookStatus.wish
                          ? null
                          : GripAction(
                              label: context.l10n.pileStartReading,
                              onInvoke: _startReading,
                            ),
                      child: face,
                    )
                  : GestureDetector(onTap: onTap, child: face),
            ),
          ),
        ),
      ),
    );
    final turn = widget.turn;
    final turned = turn == null ? spine : _turned(turn, spine);
    final focus = widget.focus;
    final grown = focus == null
        ? turned
        : _FocusGrow(focus: focus, bookId: book.id, child: turned);
    final sway = widget.sway;
    return Center(
      child: sway == null
          ? _Posed(pose: rest, child: grown)
          : ListenableBuilder(
              listenable: sway,
              builder: (context, child) => _Posed(
                pose: sway.poseFor(rest, row: widget.row, count: widget.count),
                child: child!,
              ),
              child: grown,
            ),
    );
  }

  Widget _turned(PileTurn turn, Widget spine) {
    final book = widget.book;
    final painter = BookSpine.painterFor(context, book, age: widget.age);
    final ink = painter.bodyOpacity;
    final size = SpineMetrics.size(book, baseLength: widget.baseLength);
    final end = SpineEnd(
      size: size,
      board: painter.board(size.height),
      edge: painter.edgeInk,
      cover: painter.fadedCover.withValues(alpha: painter.fadedCover.a * ink),
      pages: painter.agedPageBlock.withValues(
        alpha: painter.agedPageBlock.a * ink,
      ),
    );
    return ListenableBuilder(
      listenable: turn,
      builder: (context, child) => Turned(
        angle: turn.angleFor(row: widget.row, count: widget.count),
        end: end,
        child: child!,
      ),
      child: spine,
    );
  }
}

class _Posed extends StatelessWidget {
  const new({required this.pose, required this.child});

  final SpineRestPose pose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(pose.offsetX, 0),
      child: Transform.rotate(angle: pose.rotation, child: child),
    );
  }
}

class _FocusGrow extends StatefulWidget {
  const new({required this.focus, required this.bookId, required this.child});

  final ValueListenable<Book?> focus;
  final String bookId;
  final Widget child;

  @override
  State<_FocusGrow> createState() => _FocusGrowState();
}

class _FocusGrowState extends State<_FocusGrow>
    with SingleTickerProviderStateMixin {
  late bool _focused = _isFocused;
  late final _scale = AnimationController.unbounded(
    vsync: this,
    value: _focused ? AppMotion.focusScale : 1,
  );

  bool get _isFocused => widget.focus.value?.id == widget.bookId;

  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(_FocusGrow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focus != widget.focus) {
      oldWidget.focus.removeListener(_changed);
      widget.focus.addListener(_changed);
    }
    _changed();
  }

  void _changed() {
    final focused = _isFocused;
    if (focused == _focused) return;
    _focused = focused;
    _scale.animateWith(
      SpringSimulation(
        AppMotion.springSnappy,
        _scale.value,
        focused ? AppMotion.focusScale : 1,
        _scale.velocity,
      ),
    );
  }

  @override
  void dispose() {
    widget.focus.removeListener(_changed);
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
