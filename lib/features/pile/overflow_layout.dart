import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_layout.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:material_ui/material_ui.dart';

abstract final class OverflowLayout {
  static const _tiltSalt = 0x0f17;

  static Map<String, ScatterPose> beside(
    List<ScatterItem> items, {
    required double width,
    required double floor,
    required double pileHalfWidth,
    required double gap,
  }) {
    if (items.isEmpty) return const {};
    final middle = width / 2;
    final rowHeight = items.map((item) => item.size.width).reduce(math.max);
    var right = middle + pileHalfWidth + gap;
    var left = middle - pileHalfWidth - gap;
    var bottom = floor;
    final poses = <String, ScatterPose>{};
    for (final (index, item) in items.indexed) {
      final thickness = item.size.height;
      bool fits(bool toRight) =>
          toRight ? right + thickness / 2 <= width : left - thickness / 2 >= 0;
      var toRight = index.isEven;
      if (!fits(toRight)) toRight = !toRight;
      if (!fits(toRight) && (right > middle + pileHalfWidth + gap)) {
        bottom -= rowHeight + gap;
        right = middle + pileHalfWidth + gap;
        left = middle - pileHalfWidth - gap;
        toRight = true;
      }
      final x = toRight ? right + thickness / 2 : left - thickness / 2;
      if (toRight) {
        right += thickness + gap;
      } else {
        left -= thickness + gap;
      }
      poses[item.id] = (
        center: Offset(x, bottom - item.size.width / 2),
        angle:
            -math.pi / 2 +
            (StableSeed.unit(item.id, salt: _tiltSalt) * 2 - 1) *
                AppMotion.smashGridMaxRotationDegrees *
                math.pi /
                180,
      );
    }
    return poses;
  }
}
