import 'dart:math' as math;

import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:book_shelved/features/pile/scatter/scatter_world.dart';
import 'package:material_ui/material_ui.dart';

typedef ScatterItem = ({String id, Size size});

typedef Tip = ({Offset velocity, double spin});

abstract final class ScatterLayout {
  static const _spinSalt = 0x5917;
  static const _dropSalt = 0xd709;
  static const _tiltSalt = 0x7117;
  static const _gridSalt = 0x9e1d;
  static const _kickSalt = 0x6c1c;
  static const _liftSalt = 0x11f7;
  static const _layerSalt = 0x1a7e;
  static const _lowerSalt = 0x10e5;

  static Walls walls(Size area) {
    final width =
        (area.width - 2 * AppMotion.smashFitMargin) / AppMotion.smashMinZoom;
    final room = math.max(width, area.width);
    return (left: (area.width - room) / 2, right: (area.width + room) / 2);
  }

  static double weight(Size size) =>
      ((size.height - SpineMetrics.minThickness) /
              (SpineMetrics.heavyThickness - SpineMetrics.minThickness))
          .clamp(0, 1);

  static double windup(double progress) {
    final t = progress.clamp(0.0, 1.0);
    return _radians(AppMotion.smashLeanDegrees) * t * t +
        _radians(AppMotion.smashTremorDegrees) *
            t *
            math.sin(2 * math.pi * AppMotion.smashTremorCycles * t);
  }

  static ScatterPose lean(
    ScatterPose pose, {
    required Offset pivot,
    required double angle,
  }) {
    final arm = pose.center - pivot;
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    return (
      center:
          pivot +
          Offset(arm.dx * cos - arm.dy * sin, arm.dx * sin + arm.dy * cos),
      angle: pose.angle + angle,
    );
  }

  static Map<String, ScatterPose> above(
    Iterable<ScatterItem> items, {
    required double top,
    required double centerX,
  }) {
    final poses = <String, ScatterPose>{};
    var bottom = top;
    for (final item in items) {
      final rest = SpineRestPose.of(item.id);
      poses[item.id] = (
        center: Offset(centerX + rest.offsetX, bottom - item.size.height / 2),
        angle: rest.rotation,
      );
      bottom -= item.size.height;
    }
    return poses;
  }

  static ScatterPose lowered(String id, ScatterPose pose) {
    final lowest =
        -AppMotion.smashCheapDrop * (1 + StableSeed.unit(id, salt: _lowerSalt));
    return pose.center.dy >= lowest
        ? pose
        : (center: Offset(pose.center.dx, lowest), angle: pose.angle);
  }

  static Tip tip(String id, ScatterPose pose, {required Offset pivot}) {
    const spin = AppMotion.smashTipSpin;
    var arm = pose.center - pivot;
    if (arm.distance > AppMotion.smashTipMaxArm) {
      arm = arm / arm.distance * AppMotion.smashTipMaxArm;
    }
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

  static ScatterPose drop(
    ScatterItem item, {
    required double left,
    required double right,
    required double top,
  }) {
    final double room = math.max(0, right - left - item.size.width);
    return (
      center: Offset(
        left +
            item.size.width / 2 +
            room * StableSeed.unit(item.id, salt: _dropSalt),
        top - AppMotion.smashDropHeight - item.size.height,
      ),
      angle:
          _spread(item.id, _tiltSalt) *
          _radians(AppMotion.smashDropRotationDegrees),
    );
  }

  static Map<String, ScatterPose> grid(
    List<ScatterItem> items, {
    required double left,
    required double right,
    required double floor,
    required double rowHeight,
  }) {
    const gap = AppMotion.smashGridGap;
    final poses = <String, ScatterPose>{};
    var x = left;
    var rowBottom = floor;
    for (final item in items) {
      final width = item.size.height;
      if (x + width > right - gap && x > left) {
        x = left;
        rowBottom -= rowHeight + gap;
      }
      poses[item.id] = (
        center: Offset(x + width / 2, rowBottom - item.size.width / 2),
        angle:
            math.pi / 2 +
            _spread(item.id, _gridSalt) *
                _radians(AppMotion.smashGridMaxRotationDegrees),
      );
      x += width + gap;
    }
    return poses;
  }

  static Rect bounds(Iterable<(ScatterPose, Size)> books) {
    Rect? box;
    for (final (pose, size) in books) {
      final cos = math.cos(pose.angle).abs();
      final sin = math.sin(pose.angle).abs();
      final half = Offset(
        (size.width * cos + size.height * sin) / 2,
        (size.width * sin + size.height * cos) / 2,
      );
      final rect = Rect.fromPoints(pose.center - half, pose.center + half);
      box = box?.expandToInclude(rect) ?? rect;
    }
    return box ?? Rect.zero;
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
