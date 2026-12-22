class WrappedSeason {
  const new({this.now = DateTime.now, this.forced = forcedByFlag});

  static const forcedByFlag = bool.fromEnvironment('FORCE_WRAPPED');

  final DateTime Function() now;
  final bool forced;

  int? get openYear {
    final today = now();
    return forced || today.month == DateTime.december ? today.year : null;
  }
}
