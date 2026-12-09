import 'package:material_ui/material_ui.dart';

const _ink8 = Color.from(
  alpha: 0.08,
  red: 28 / 255,
  green: 26 / 255,
  blue: 23 / 255,
);
const _ink12 = Color.from(
  alpha: 0.12,
  red: 28 / 255,
  green: 26 / 255,
  blue: 23 / 255,
);
const _ink18 = Color.from(
  alpha: 0.18,
  red: 28 / 255,
  green: 26 / 255,
  blue: 23 / 255,
);
const _black30 = Color.from(alpha: 0.30, red: 0, green: 0, blue: 0);
const _black40 = Color.from(alpha: 0.40, red: 0, green: 0, blue: 0);
const _black50 = Color.from(alpha: 0.50, red: 0, green: 0, blue: 0);

class AppElevation extends ThemeExtension<AppElevation> {
  const new({required this.low, required this.mid, required this.high});

  static const light = AppElevation(
    low: [BoxShadow(color: _ink8, offset: Offset(0, 1), blurRadius: 2)],
    mid: [BoxShadow(color: _ink12, offset: Offset(0, 4), blurRadius: 12)],
    high: [BoxShadow(color: _ink18, offset: Offset(0, 12), blurRadius: 32)],
  );

  static const dark = AppElevation(
    low: [BoxShadow(color: _black30, offset: Offset(0, 1), blurRadius: 2)],
    mid: [BoxShadow(color: _black40, offset: Offset(0, 4), blurRadius: 12)],
    high: [BoxShadow(color: _black50, offset: Offset(0, 12), blurRadius: 32)],
  );

  static AppElevation of(BuildContext context) =>
      Theme.of(context).extension<AppElevation>()!;

  final List<BoxShadow> low;
  final List<BoxShadow> mid;
  final List<BoxShadow> high;

  @override
  AppElevation copyWith({
    List<BoxShadow>? low,
    List<BoxShadow>? mid,
    List<BoxShadow>? high,
  }) => AppElevation(
    low: low ?? this.low,
    mid: mid ?? this.mid,
    high: high ?? this.high,
  );

  @override
  AppElevation lerp(ThemeExtension<AppElevation>? other, double t) {
    if (other is! AppElevation) return this;
    List<BoxShadow> mix(List<BoxShadow> a, List<BoxShadow> b) =>
        BoxShadow.lerpList(a, b, t)!;
    return AppElevation(
      low: mix(low, other.low),
      mid: mix(mid, other.mid),
      high: mix(high, other.high),
    );
  }
}
