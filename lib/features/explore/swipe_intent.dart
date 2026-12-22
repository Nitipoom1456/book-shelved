import 'dart:ui';

import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';

abstract final class SwipeIntent {
  static SwipeDirection? at(Offset drag, double width) {
    final direction = _towards(drag);
    return direction != null &&
            _along(direction, drag) >= width * AppMotion.exploreTurn
        ? direction
        : null;
  }

  static SwipeDirection? onRelease(Offset drag, Offset velocity, double width) {
    final reached = at(drag, width);
    if (reached != null) {
      final goingBack = _along(reached, velocity) <= -AppMotion.exploreFling;
      return goingBack ? null : reached;
    }
    final flung = _towards(velocity);
    return flung != null &&
            _along(flung, velocity) >= AppMotion.exploreFling &&
            _along(flung, drag) > 0
        ? flung
        : null;
  }

  static double progress(Offset drag, double width) =>
      (drag.distance / (width * AppMotion.exploreTurn)).clamp(0, 1);

  static Offset vector(SwipeDirection direction) => switch (direction) {
    SwipeDirection.skip => const Offset(-1, 0),
    SwipeDirection.want => const Offset(1, 0),
    SwipeDirection.have => const Offset(0, -1),
  };

  static double _along(SwipeDirection direction, Offset offset) {
    final way = vector(direction);
    return way.dx * offset.dx + way.dy * offset.dy;
  }

  static SwipeDirection? _towards(Offset offset) {
    if (offset.dy < 0 && offset.dy.abs() > offset.dx.abs()) {
      return SwipeDirection.have;
    }
    if (offset.dx == 0 || offset.dy > offset.dx.abs()) return null;
    return offset.dx > 0 ? SwipeDirection.want : SwipeDirection.skip;
  }
}
