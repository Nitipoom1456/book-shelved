import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/drag/spine_press_recognizer.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

class GripAction {
  const new({required this.label, required this.onInvoke});

  final String label;
  final VoidCallback onInvoke;
}

class Grip extends StatefulWidget {
  const new({
    required this.book,
    required this.source,
    required this.onTap,
    required this.child,
    super.key,
    this.rotation = 0,
    this.action,
  });

  final Book book;
  final DragSource source;
  final VoidCallback onTap;
  final Widget child;
  final double rotation;
  final GripAction? action;

  @override
  State<Grip> createState() => _GripState();
}

class _GripState extends State<Grip> with SingleTickerProviderStateMixin {
  late final _jiggle = AnimationController(
    vsync: this,
    duration: AppMotion.jiggle,
  );
  bool _dragging = false;

  double get _jiggleAngle {
    if (!_jiggle.isAnimating) return 0;
    final t = _jiggle.value;
    return AppMotion.jiggleMaxRotationDegrees *
        math.pi /
        180 *
        math.sin(2 * math.pi * AppMotion.jiggleCycles * t) *
        (1 - t);
  }

  void _jiggled() {
    Haptics.of(context).light().ignore();
    if (AppMotion.reduceMotion(context)) return;
    _jiggle.forward(from: 0).ignore();
  }

  void _lifted(Offset pointer) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    _jiggle.reset();
    if (widget.source == DragSource.pile) {
      CoverThumbnail.precache(
        context,
        width: AppSizes.deskCover,
        coverUrl: widget.book.coverUrl,
        coverPath: widget.book.coverPath,
      ).ignore();
    }
    _dragging = DeskDragScope.of(context).lift(
      book: widget.book,
      source: widget.source,
      child: widget.child,
      center: box.localToGlobal(box.size.center(Offset.zero)),
      size: box.size,
      scale:
          (box.localToGlobal(const Offset(1, 0)) -
                  box.localToGlobal(Offset.zero))
              .distance,
      rotation: widget.rotation,
      pointer: pointer,
      haptics: Haptics.of(context),
      reduceMotion: AppMotion.reduceMotion(context),
    );
  }

  void _moved(Offset pointer, Offset velocity) {
    if (_dragging) DeskDragScope.of(context).move(pointer, velocity);
  }

  void _released(Offset velocity) {
    if (!_dragging) return;
    _dragging = false;
    DeskDragScope.of(context).release();
  }

  void _cancelled() {
    if (!_dragging) return;
    _dragging = false;
    DeskDragScope.of(context).cancel();
  }

  @override
  void dispose() {
    _jiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drag = DeskDragScope.of(context);
    final action = widget.action;
    return Semantics(
      onTap: widget.onTap,
      customSemanticsActions: {
        if (action != null)
          CustomSemanticsAction(label: action.label): action.onInvoke,
      },
      child: RawGestureDetector(
        excludeFromSemantics: true,
        gestures: {
          SpinePressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<SpinePressGestureRecognizer>(
                () => SpinePressGestureRecognizer(debugOwner: this),
                (recognizer) => recognizer
                  ..onTap = widget.onTap
                  ..onJiggle = _jiggled
                  ..onLift = _lifted
                  ..onMove = _moved
                  ..onRelease = _released
                  ..onCancel = _cancelled,
              ),
        },
        child: ValueListenableBuilder(
          valueListenable: drag.hidden,
          builder: (context, hidden, child) =>
              Opacity(opacity: hidden == widget.book.id ? 0 : 1, child: child),
          child: AnimatedBuilder(
            animation: _jiggle,
            builder: (context, child) =>
                Transform.rotate(angle: _jiggleAngle, child: child),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
