import 'package:book_shelved/core/notifications/reminder.dart';

abstract final class ReminderPlanner {
  static const window = Duration(days: 30);
  static const quietFromHour = 22;
  static const quietUntilHour = 8;
  static const resumeHour = 9;
  static const perWeek = 4;
  static const week = Duration(days: 7);
  static const backOffAfter = 3;
  static const maxPending = 64;

  static List<Reminder> plan({
    required List<Reminder> candidates,
    required DateTime now,
    required List<Delivery> history,
    Set<ReminderKind> enabled = const {...ReminderKind.values},
  }) {
    final delivered = {for (final d in history) d.id};
    final since = history.isEmpty ? now : _latest(history);
    final until = now.add(window);
    final shifted = [
      for (final reminder in candidates)
        if (enabled.contains(reminder.kind) && !delivered.contains(reminder.id))
          reminder.at(outOfQuietHours(reminder.due)),
    ].where((r) => r.due.isAfter(since) && !r.due.isAfter(until)).toList();

    final busyDays = {for (final d in history) _day(d.at)};
    final bestPerDay = <DateTime, Reminder>{};
    for (final reminder in shifted..sort(_byImportance)) {
      final day = _day(reminder.due);
      if (busyDays.contains(day)) continue;
      bestPerDay.putIfAbsent(day, () => reminder);
    }

    final times = [for (final d in history) d.at];
    final accepted = <Reminder>[];
    for (final reminder in bestPerDay.values.toList()..sort(_byImportance)) {
      if (!_fitsWeek(reminder.due, times)) continue;
      times.add(reminder.due);
      accepted.add(reminder);
    }
    accepted.sort(_byTime);

    final kept = backingOff(history) ? _everyOther(accepted) : accepted;
    return kept.where((r) => r.due.isAfter(now)).take(maxPending).toList();
  }

  static DateTime outOfQuietHours(DateTime due) {
    if (due.hour >= quietFromHour) {
      return DateTime(due.year, due.month, due.day + 1, resumeHour);
    }
    if (due.hour < quietUntilHour) {
      return DateTime(due.year, due.month, due.day, resumeHour);
    }
    return due;
  }

  static bool backingOff(List<Delivery> history) {
    if (history.length < backOffAfter) return false;
    final recent = [...history]..sort((a, b) => a.at.compareTo(b.at));
    return recent.reversed.take(backOffAfter).every((d) => !d.opened);
  }

  static List<Reminder> _everyOther(List<Reminder> reminders) => [
    for (final (index, reminder) in reminders.indexed)
      if (index.isOdd) reminder,
  ];

  static bool _fitsWeek(DateTime at, List<DateTime> times) {
    final starts = [
      at,
      for (final t in times)
        if (t.isAfter(at.subtract(week)) && !t.isAfter(at)) t,
    ];
    for (final start in starts) {
      final end = start.add(week);
      final inWindow = times
          .where((t) => !t.isBefore(start) && t.isBefore(end))
          .length;
      if (inWindow + 1 > perWeek) return false;
    }
    return true;
  }

  static DateTime _latest(List<Delivery> history) =>
      history.map((d) => d.at).reduce((a, b) => a.isAfter(b) ? a : b);

  static DateTime _day(DateTime at) => DateTime(at.year, at.month, at.day);

  static int _byImportance(Reminder a, Reminder b) {
    final kind = a.kind.index.compareTo(b.kind.index);
    if (kind != 0) return kind;
    return _byTime(a, b);
  }

  static int _byTime(Reminder a, Reminder b) {
    final time = a.due.compareTo(b.due);
    return time != 0 ? time : a.id.compareTo(b.id);
  }
}
