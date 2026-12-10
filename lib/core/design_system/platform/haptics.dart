import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class Haptics {
  const new _(this._platform);

  factory of(BuildContext context) => Haptics._(Theme.of(context).platform);

  final TargetPlatform _platform;

  Future<void> light() => HapticFeedback.lightImpact();

  Future<void> medium() => switch (_platform) {
    TargetPlatform.iOS || TargetPlatform.macOS => HapticFeedback.mediumImpact(),
    _ => HapticFeedback.heavyImpact(),
  };

  Future<void> heavy() => HapticFeedback.heavyImpact();

  Future<void> selection() => HapticFeedback.selectionClick();
}
