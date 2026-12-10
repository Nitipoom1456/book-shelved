import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:equatable/equatable.dart';

class SpineRestPose extends Equatable {
  const new({required this.rotation, required this.offsetX});

  factory of(String bookId) => SpineRestPose(
    rotation:
        _spread(bookId, _rotationSalt) *
        AppMotion.restMaxRotationDegrees *
        math.pi /
        180,
    offsetX: _spread(bookId, _offsetSalt) * AppMotion.restMaxOffset,
  );

  static const _rotationSalt = 0x7117;
  static const _offsetSalt = 0x0ff5;

  final double rotation;
  final double offsetX;

  static double _spread(String bookId, int salt) =>
      StableSeed.unit(bookId, salt: salt) * 2 - 1;

  @override
  List<Object?> get props => [rotation, offsetX];
}
