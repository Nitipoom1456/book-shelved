import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ids = [for (var i = 0; i < 500; i++) 'book-$i'];
  const maxRotation = AppMotion.restMaxRotationDegrees * math.pi / 180;

  test('is the same for the same book every time', () {
    expect(SpineRestPose.of('book-1'), SpineRestPose.of('book-1'));
    expect(SpineRestPose.of('book-1'), isNot(SpineRestPose.of('book-2')));
  });

  test('tilts within ±1.5° and shifts within ±12 px', () {
    for (final id in ids) {
      final pose = SpineRestPose.of(id);
      expect(pose.rotation.abs(), lessThanOrEqualTo(maxRotation));
      expect(pose.offsetX.abs(), lessThanOrEqualTo(AppMotion.restMaxOffset));
    }
  });

  test('uses both directions and most of the range', () {
    final poses = ids.map(SpineRestPose.of).toList();
    final rotations = poses.map((p) => p.rotation);
    final offsets = poses.map((p) => p.offsetX);
    expect(rotations.reduce(math.min), lessThan(-maxRotation * 0.9));
    expect(rotations.reduce(math.max), greaterThan(maxRotation * 0.9));
    expect(offsets.reduce(math.min), lessThan(-AppMotion.restMaxOffset * 0.9));
    expect(
      offsets.reduce(math.max),
      greaterThan(AppMotion.restMaxOffset * 0.9),
    );
  });

  test('tilt and shift are independent of each other', () {
    final sameSign = ids
        .map(SpineRestPose.of)
        .where((p) => p.rotation.sign == p.offsetX.sign);
    expect(sameSign.length, inInclusiveRange(200, 300));
  });
}
