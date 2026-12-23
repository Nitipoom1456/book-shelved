class Season {
  const new({
    required this.startMonth,
    required this.startDay,
    required this.endMonth,
    required this.endDay,
  });

  final int startMonth;
  final int startDay;
  final int endMonth;
  final int endDay;

  bool contains(DateTime moment) {
    final local = moment.toLocal();
    final day = _dayKey(local.month, local.day);
    final start = _dayKey(startMonth, startDay);
    final end = _dayKey(endMonth, endDay);
    return start <= end
        ? day >= start && day <= end
        : day >= start || day <= end;
  }

  static int _dayKey(int month, int day) => month * 100 + day;
}

sealed class ThemeKind {
  const new();
}

final class PresetTheme extends ThemeKind {
  const new();
}

final class SeasonalTheme extends ThemeKind {
  const new(this.season);

  final Season season;
}

final class CustomThemeKind extends ThemeKind {
  const new();
}
