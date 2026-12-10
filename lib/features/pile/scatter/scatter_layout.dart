import 'dart:math' as math;

import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:material_ui/material_ui.dart';

typedef ScatterItem = ({String id, Size size});

typedef Tip = ({Offset velocity, double spin});

abstract final class ScatterLayout {
  static const _heapSalt = 0x4ea9;
  static const _spinSalt = 0x5917;
  static const _dropSalt = 0xd709;
  static const _tiltSalt = 0x7117;
  static const _gridSalt = 0x9e1d;
  static const _kickSalt = 0x6c1c;
  static const _liftSalt = 0x11f7;
  static const _layerSalt = 0x1a7e;

  static bool isHeap(ScatterPose pose) => pose.center.dx < 0;

  static Map<String, ScatterPose> heap(
    Iterable<ScatterItem> items, {
    required double top,
  }) {
    final poses = <String, ScatterPose>{};
    var bottom = top;
    for (final item in items) {
      poses[item.id] = (
        center: Offset(
          AppMotion.smashHeapReveal - item.size.width / 2,
          bottom - item.size.height / 2,
        ),
        angle:
            _spread(item.id, _heapSalt) *
            _radians(AppMotion.smashHeapMaxRotationDegrees),
      );
      bottom -= item.size.height * AppMotion.smashHeapOverlap;
    }
    return poses;
  }

  static double heapTop(
    Iterable<(ScatterPose, Size)> heap, {
    required double floor,
  }) => heap.fold(
    floor,
    (top, entry) => math.min(
      top,
      entry.$1.center.dy +
          entry.$2.height / 2 -
          entry.$2.height * AppMotion.smashHeapOverlap,
    ),
  );

  static Rect? heapRect(
    Iterable<(ScatterPose, Size)> heap, {
    required double floor,
  }) {
    if (heap.isEmpty) return null;
    final top = heap.fold(
      floor,
      (top, entry) => math.min(top, entry.$1.center.dy - entry.$2.height / 2),
    );
    final widest = heap.fold<double>(
      0,
      (widest, entry) => math.max(widest, entry.$2.width),
    );
    return Rect.fromLTRB(-widest, top, AppMotion.smashHeapReveal, floor);
  }

  static Tip tip(String id, ScatterPose pose, {required Offset pivot}) {
    const spin = AppMotion.smashTipSpin;
    final arm = pose.center - pivot;
    final kick = Offset(
      _spread(id, _kickSalt) * AppMotion.smashKick,
      -StableSeed.unit(id, salt: _liftSalt) * AppMotion.smashKick,
    );
    return (
      velocity: Offset(-spin * arm.dy, spin * arm.dx) + kick,
      spin: spin + _spread(id, _spinSalt) * AppMotion.smashSpinJitter,
    );
  }

  static int layer(String id) =>
      StableSeed.hash(id, salt: _layerSalt) % AppMotion.smashLayers;

  static ScatterPose drop(ScatterItem item, {required Size area}) {
    final double room = math.max(0, area.width - item.size.width);
    return (
      center: Offset(
        item.size.width / 2 + room * StableSeed.unit(item.id, salt: _dropSalt),
        -AppMotion.smashDropHeight - item.size.height,
      ),
      angle:
          _spread(item.id, _tiltSalt) *
          _radians(AppMotion.smashDropRotationDegrees),
    );
  }

  static Map<String, ScatterPose> grid(
    List<ScatterItem> items, {
    required Size area,
    required double floor,
    required double left,
    required double rowHeight,
  }) {
    const gap = AppMotion.smashGridGap;
    final poses = <String, ScatterPose>{};
    var x = left;
    var rowBottom = floor;
    for (final item in items) {
      final width = item.size.height;
      if (x + width > area.width - gap && x > left) {
        x = left;
        rowBottom -= rowHeight + gap;
      }
      if (rowBottom - rowHeight < 0) break;
      poses[item.id] = (
        center: Offset(x + width / 2, rowBottom - item.size.width / 2),
        angle:
            -math.pi / 2 +
            _spread(item.id, _gridSalt) *
                _radians(AppMotion.smashGridMaxRotationDegrees),
      );
      x += width + gap;
    }
    return poses;
  }

  static ScatterPosition stored(String id, ScatterPose pose, Size area) =>
      ScatterPosition(
        bookId: id,
        x: pose.center.dx / area.width,
        y: pose.center.dy / area.height,
        angle: pose.angle,
      );

  static ScatterPose restored(ScatterPosition position, Size area) => (
    center: Offset(position.x * area.width, position.y * area.height),
    angle: position.angle,
  );

  static double _spread(String id, int salt) =>
      StableSeed.unit(id, salt: salt) * 2 - 1;

  static double _radians(double degrees) => degrees * math.pi / 180;
}
