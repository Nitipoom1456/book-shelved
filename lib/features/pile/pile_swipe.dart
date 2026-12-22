import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

abstract interface class PileSwipeFollower {
  void grab(Offset position);

  void drag(double delta);

  void release(double velocity);
}

class PileSwipe {
  new({required this.pages});

  final PageController pages;
  final _followers = <PileSwipeFollower>{};
  final _keepers = <BuildContext>{};
  final _pausers = <Object>{};
  Drag? _drag;
  bool _swiping = false;
  int _from = 0;

  void follow(PileSwipeFollower follower) => _followers.add(follower);

  void unfollow(PileSwipeFollower follower) => _followers.remove(follower);

  void keep(BuildContext area) => _keepers.add(area);

  void drop(BuildContext area) => _keepers.remove(area);

  void pause(Object owner) => _pausers.add(owner);

  void resume(Object owner) => _pausers.remove(owner);

  bool allowsAt(Offset position) =>
      _pausers.isEmpty &&
      !_keepers.any((area) {
        final box = area.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize) return false;
        return (Offset.zero & box.size).contains(box.globalToLocal(position));
      });

  void start(DragStartDetails details) {
    if (!pages.hasClients) return;
    _swiping = true;
    _from = pages.page!.round();
    _drag = pages.position.drag(details, () => _drag = null);
    for (final follower in _followers.toList()) {
      follower.grab(details.globalPosition);
    }
  }

  void update(DragUpdateDetails details) {
    _drag?.update(details);
    for (final follower in _followers.toList()) {
      follower.drag(details.primaryDelta ?? 0);
    }
  }

  bool end(DragEndDetails details, {required bool calm}) {
    if (!_swiping) return false;
    final velocity = details.primaryVelocity ?? 0;
    for (final follower in _followers.toList()) {
      follower.release(velocity);
    }
    return _settle(_target(velocity), calm: calm);
  }

  bool cancel({required bool calm}) {
    if (!_swiping) return false;
    for (final follower in _followers.toList()) {
      follower.release(0);
    }
    return _settle(_from, calm: calm);
  }

  int _target(double velocity) {
    final moved = (pages.hasClients ? pages.page! : _from) - _from;
    if (velocity <= -AppMotion.pileSwipeFling) {
      return moved < 0 ? _from : _from + 1;
    }
    if (velocity >= AppMotion.pileSwipeFling) {
      return moved > 0 ? _from : _from - 1;
    }
    if (moved >= AppMotion.pileSwipeTurn) return _from + 1;
    if (moved <= -AppMotion.pileSwipeTurn) return _from - 1;
    return _from;
  }

  bool _settle(int target, {required bool calm}) {
    _swiping = false;
    _drag?.cancel();
    _drag = null;
    if (!pages.hasClients) return false;
    final position = pages.position;
    final last = (position.maxScrollExtent / position.viewportDimension)
        .round();
    final page = target.clamp(0, last);
    if (calm) {
      pages.jumpToPage(page);
    } else {
      pages
          .animateToPage(
            page,
            duration: AppMotion.standard,
            curve: AppMotion.standardCurve,
          )
          .ignore();
    }
    return page != _from;
  }
}

class PileSwipeRecognizer extends HorizontalDragGestureRecognizer {
  new({super.debugOwner}) {
    onEnd = _ended;
  }

  bool Function(Offset position)? allowedAt;
  GestureDragEndCallback? onRelease;
  bool _interrupted = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _interrupted = false;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerCancelEvent) _interrupted = true;
    super.handleEvent(event);
  }

  void _ended(DragEndDetails details) =>
      _interrupted ? onCancel?.call() : onRelease?.call(details);

  @override
  bool isPointerAllowed(PointerEvent event) =>
      super.isPointerAllowed(event) &&
      (allowedAt?.call(event.position) ?? true);
}

class PileSwipeScope extends InheritedWidget {
  const new({required this.swipe, required super.child, super.key});

  final PileSwipe swipe;

  static PileSwipe? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PileSwipeScope>()?.swipe;

  @override
  bool updateShouldNotify(PileSwipeScope oldWidget) => swipe != oldWidget.swipe;
}
