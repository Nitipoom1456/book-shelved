import 'dart:async';
import 'dart:math' as math;

import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_labels.dart';
import 'package:book_shelved/features/explore/explore_state.dart';
import 'package:book_shelved/features/explore/swipe_intent.dart';
import 'package:book_shelved/features/explore/widgets/explore_card_view.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

class ExploreStack extends StatefulWidget {
  const new({
    required this.top,
    required this.next,
    required this.last,
    required this.end,
    required this.onSwipe,
    required this.onOpen,
    this.haveGoesTo,
    super.key,
  });

  static const topKey = Key('explore-top-card');

  final ExploreCard? top;
  final ExploreCard? next;
  final SwipeStep? last;
  final Widget end;
  final bool Function(SwipeDirection direction) onSwipe;
  final VoidCallback onOpen;
  final String? haveGoesTo;

  @override
  State<ExploreStack> createState() => _ExploreStackState();
}

class _Leaving {
  new({
    required this.card,
    required this.direction,
    required this.from,
    required this.flight,
  });

  final ExploreCard card;
  final SwipeDirection direction;
  final Offset from;
  final AnimationController flight;
}

class _ExploreStackState extends State<ExploreStack>
    with TickerProviderStateMixin {
  final _drag = ValueNotifier<Offset>(Offset.zero);
  late final _home = AnimationController.unbounded(vsync: this)
    ..addListener(_goingHome);
  late final _appear = AnimationController(
    vsync: this,
    duration: AppMotion.exploreReduced,
    value: 1,
  );
  final _leaving = <_Leaving>[];
  Offset _homeFrom = Offset.zero;
  SwipeDirection? _stamp;
  Size _size = Size.zero;

  bool get _calm => AppMotion.reduceMotion(context);

  @override
  void didUpdateWidget(ExploreStack old) {
    super.didUpdateWidget(old);
    final before = old.top?.key;
    final now = widget.top?.key;
    if (before == now) return;
    final last = widget.last;
    final undone = old.last;
    if (last != null && last.card.key == before) {
      _leave(last);
    } else if (last == null && undone != null && undone.card.key == now) {
      _return(undone);
    } else {
      _reset();
    }
  }

  void _reset() {
    _home.stop();
    _drag.value = Offset.zero;
    _stamp = null;
    _appear.value = 1;
  }

  Offset _away(SwipeDirection direction) {
    final way = SwipeIntent.vector(direction);
    return Offset(way.dx * _size.width, way.dy * _size.height) *
        AppMotion.exploreFlightReach;
  }

  void _leave(SwipeStep step) {
    final leaving = _Leaving(
      card: step.card,
      direction: step.direction,
      from: _drag.value,
      flight: AnimationController(
        vsync: this,
        duration: _calm ? AppMotion.exploreReduced : AppMotion.exploreFlight,
      ),
    );
    _reset();
    _leaving.add(leaving);
    Haptics.of(context).medium().ignore();
    leaving.flight
      ..addStatusListener((status) {
        if (status.isCompleted) setState(() => _drop(leaving));
      })
      ..forward().ignore();
  }

  void _drop(_Leaving leaving) {
    if (_leaving.remove(leaving)) leaving.flight.dispose();
  }

  void _return(SwipeStep step) {
    _reset();
    [
      for (final leaving in _leaving)
        if (leaving.card.key == step.card.key) leaving,
    ].forEach(_drop);
    if (_calm) {
      _appear.forward(from: 0).ignore();
    } else {
      _drag.value = _away(step.direction);
      _goHome(Offset.zero);
    }
  }

  void _goHome(Offset velocity) {
    _homeFrom = _drag.value;
    final distance = _homeFrom.distance;
    if (distance == 0) return;
    final speed =
        -(velocity.dx * _homeFrom.dx + velocity.dy * _homeFrom.dy) /
        (distance * distance);
    _home
        .animateWith(
          SpringSimulation(
            AppMotion.spring(context, AppMotion.springSoft),
            0,
            1,
            speed,
            snapToEnd: true,
          ),
        )
        .ignore();
  }

  void _goingHome() => _drag.value = _homeFrom * (1 - _home.value);

  void _started(DragStartDetails _) => _home.stop();

  void _dragged(DragUpdateDetails details) {
    _drag.value += details.delta;
    final stamp = SwipeIntent.at(_drag.value, _size.width);
    if (stamp == _stamp) return;
    if (stamp != null) Haptics.of(context).light().ignore();
    setState(() => _stamp = stamp);
  }

  void _released(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond;
    final direction = SwipeIntent.onRelease(_drag.value, velocity, _size.width);
    if (direction != null && widget.onSwipe(direction)) return;
    setState(() => _stamp = null);
    _goHome(velocity);
  }

  void _cancelled() {
    setState(() => _stamp = null);
    _goHome(Offset.zero);
  }

  double _tilt(Offset drag) {
    if (_calm || _size.width == 0) return 0;
    final reach = _size.width * AppMotion.exploreTiltReach;
    return (drag.dx / reach).clamp(-1.0, 1.0) *
        AppMotion.exploreTiltDegrees *
        math.pi /
        180;
  }

  Widget _posed(Offset offset, Widget child) => Transform.translate(
    offset: offset,
    child: Transform.rotate(angle: _tilt(offset), child: child),
  );

  Widget _topCard(ExploreCard card) {
    final l10n = context.l10n;
    return FadeTransition(
      opacity: _appear,
      child: ValueListenableBuilder<Offset>(
        valueListenable: _drag,
        builder: (context, drag, child) => _posed(drag, child!),
        child: Semantics(
          container: true,
          button: true,
          label: [
            card.book.title,
            ...card.book.authors,
            card.reason.label(l10n),
          ].join(', '),
          hint: l10n.exploreDetails,
          onTap: widget.onOpen,
          customSemanticsActions: {
            for (final direction in SwipeDirection.values)
              CustomSemanticsAction(label: direction.label(l10n)): () =>
                  widget.onSwipe(direction),
          },
          excludeSemantics: true,
          child: GestureDetector(
            key: ExploreStack.topKey,
            behavior: HitTestBehavior.opaque,
            onTap: widget.onOpen,
            onPanStart: _started,
            onPanUpdate: _dragged,
            onPanEnd: _released,
            onPanCancel: _cancelled,
            child: ExploreCardView(
              card: card,
              stamp: _stamp,
              haveGoesTo: widget.haveGoesTo,
            ),
          ),
        ),
      ),
    );
  }

  Widget _nextCard(ExploreCard card) => ExcludeSemantics(
    child: ValueListenableBuilder<Offset>(
      valueListenable: _drag,
      builder: (context, drag, child) => Transform.scale(
        scale: _calm
            ? AppMotion.explorePeek
            : AppMotion.explorePeek +
                  (1 - AppMotion.explorePeek) *
                      SwipeIntent.progress(drag, _size.width),
        child: child,
      ),
      child: ExploreCardView(card: card),
    ),
  );

  Widget _leavingCard(_Leaving leaving) => IgnorePointer(
    child: ExcludeSemantics(
      child: AnimatedBuilder(
        animation: leaving.flight,
        builder: (context, child) {
          final t = AppMotion.exploreFlightCurve.transform(
            leaving.flight.value,
          );
          if (_calm) {
            return Opacity(
              opacity: 1 - leaving.flight.value,
              child: _posed(leaving.from, child!),
            );
          }
          final to =
              _away(leaving.direction) +
              (leaving.direction == SwipeDirection.have
                  ? Offset(leaving.from.dx, 0)
                  : Offset(0, leaving.from.dy));
          return _posed(Offset.lerp(leaving.from, to, t)!, child!);
        },
        child: ExploreCardView(
          card: leaving.card,
          stamp: leaving.direction,
          haveGoesTo: widget.haveGoesTo,
        ),
      ),
    ),
  );

  @override
  void dispose() {
    for (final leaving in _leaving) {
      leaving.flight.dispose();
    }
    _home.dispose();
    _appear.dispose();
    _drag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _size = box.biggest;
      final top = widget.top;
      final next = widget.next;
      return Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          if (top == null)
            widget.end
          else ...[
            if (next != null)
              KeyedSubtree(key: ValueKey(next.key), child: _nextCard(next)),
            KeyedSubtree(key: ValueKey(top.key), child: _topCard(top)),
          ],
          for (final leaving in _leaving)
            KeyedSubtree(key: ObjectKey(leaving), child: _leavingCard(leaving)),
        ],
      );
    },
  );
}
