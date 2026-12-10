import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';

class PileLayout {
  const new({
    required this.extents,
    required this.viewport,
    required this.bottomInset,
    required this.restingGap,
  });

  final List<double> extents;
  final double viewport;
  final double bottomInset;
  final double restingGap;

  double get pileExtent => extents.fold(0, (total, extent) => total + extent);

  double get line => viewport / 2;

  double get _reach => line - SpineMetrics.minThickness / 2;

  double get _restingTop => math.max(
    restingGap,
    viewport - pileExtent - AppSizes.hairline - bottomInset,
  );

  double get top => math.max(_restingTop, _reach);

  double get bottom => math.max(bottomInset, _reach - AppSizes.hairline);

  double get restingOffset => top - _restingTop;

  double get contentExtent => top + pileExtent + AppSizes.hairline + bottom;

  double rowTop(int row) =>
      top + extents.take(row).fold(0.0, (total, extent) => total + extent);

  int rowAt(double contentY) {
    var end = top;
    for (final (row, extent) in extents.indexed) {
      end += extent;
      if (contentY < end) return row;
    }
    return math.max(0, extents.length - 1);
  }

  int? focusedRow({
    required double offset,
    int? current,
    bool Function(int row)? focusable,
  }) {
    if (extents.isEmpty) return null;
    final canFocus = focusable ?? (_) => true;
    final at = offset + line;
    if (current != null && current < extents.length && canFocus(current)) {
      final start = rowTop(current);
      const slack = AppMotion.focusHysteresis;
      if (at >= start - slack && at < start + extents[current] + slack) {
        return current;
      }
    }
    final row = at < top ? 0 : rowAt(at);
    for (var distance = 0; distance < extents.length; distance++) {
      for (final candidate in {row - distance, row + distance}) {
        if (candidate >= 0 &&
            candidate < extents.length &&
            canFocus(candidate)) {
          return candidate;
        }
      }
    }
    return null;
  }
}
