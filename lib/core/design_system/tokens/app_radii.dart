import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

class AppRadii extends ThemeExtension<AppRadii> {
  const new({
    required this.xs,
    required this.sm,
    required this.md,
    required this.lg,
    required this.xl,
    required this.full,
  });

  static const standard = AppRadii(
    xs: 4,
    sm: 8,
    md: 16,
    lg: 24,
    xl: 32,
    full: 999,
  );

  static AppRadii of(BuildContext context) =>
      Theme.of(context).extension<AppRadii>()!;

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double full;

  @override
  AppRadii copyWith({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? full,
  }) => AppRadii(
    xs: xs ?? this.xs,
    sm: sm ?? this.sm,
    md: md ?? this.md,
    lg: lg ?? this.lg,
    xl: xl ?? this.xl,
    full: full ?? this.full,
  );

  @override
  AppRadii lerp(ThemeExtension<AppRadii>? other, double t) {
    if (other is! AppRadii) return this;
    double mix(double a, double b) => lerpDouble(a, b, t)!;
    return AppRadii(
      xs: mix(xs, other.xs),
      sm: mix(sm, other.sm),
      md: mix(md, other.md),
      lg: mix(lg, other.lg),
      xl: mix(xl, other.xl),
      full: mix(full, other.full),
    );
  }
}
