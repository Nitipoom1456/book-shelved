import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/notifications/reminder_planner.dart';
import 'package:flutter/widgets.dart';

typedef _Milestone = ({Book book, int years, DateTime due});

final class AnniversaryReminders implements ReminderSource {
  new(this._books, {int? Function()? usualHour})
    : _usualHour = usualHour ?? _unknown;

  static const fallbackHour = 19;
  static const firstMilestoneDays = 100;
  static const titleLength = 28;

  final BookRepository _books;
  final int? Function() _usualHour;

  @override
  ReminderKind get kind => ReminderKind.anniversary;

  @override
  Future<List<Reminder>> candidates({
    required DateTime from,
    required DateTime until,
    required AppLocalizations l10n,
  }) async {
    final hour = _deliveryHour();
    final byDay = <DateTime, List<_Milestone>>{};
    for (final book in await _books.booksWithStatus(const {BookStatus.dong})) {
      for (final milestone in _milestones(book, hour, until)) {
        if (!milestone.due.isAfter(from)) continue;
        (byDay[milestone.due] ??= []).add(milestone);
      }
    }
    return [for (final day in byDay.values) _reminder(day, l10n)];
  }

  int _deliveryHour() {
    final usual = _usualHour();
    if (usual == null ||
        usual >= ReminderPlanner.quietFromHour ||
        usual < ReminderPlanner.quietUntilHour) {
      return fallbackHour;
    }
    return usual;
  }

  static Iterable<_Milestone> _milestones(
    Book book,
    int hour,
    DateTime until,
  ) sync* {
    final since = book.dongSince.toLocal();
    DateTime at(DateTime day) => DateTime(day.year, day.month, day.day, hour);
    final hundred = at(
      DateTime(since.year, since.month, since.day + firstMilestoneDays),
    );
    if (!hundred.isAfter(until)) yield (book: book, years: 0, due: hundred);
    for (var years = 1; ; years++) {
      final due = at(_sameDay(since, since.year + years));
      if (due.isAfter(until)) return;
      yield (book: book, years: years, due: due);
    }
  }

  static DateTime _sameDay(DateTime since, int year) {
    final day = DateTime(year, since.month, since.day);
    return day.month == since.month ? day : DateTime(year, since.month + 1, 0);
  }

  static Reminder _reminder(List<_Milestone> day, AppLocalizations l10n) {
    day.sort(_longestWaitingFirst);
    final (:book, :years, :due) = day.first;
    final title = _short(book.title);
    if (day.length > 1) {
      return Reminder(
        id: 'anniversary:${_date(due)}',
        kind: ReminderKind.anniversary,
        due: due,
        title: l10n.anniversaryGroupTitle(day.length),
        body: l10n.anniversaryGroupBody(
          title,
          years == 0
              ? l10n.anniversaryAgeDays
              : l10n.anniversaryAgeYears(years),
          day.length - 1,
        ),
        route: '/',
      );
    }
    return Reminder(
      id: 'anniversary:${book.id}:${years == 0 ? '100d' : '${years}y'}',
      kind: ReminderKind.anniversary,
      due: due,
      title: switch (years) {
        0 => l10n.anniversaryHundredDaysTitle,
        1 => l10n.anniversaryOneYearTitle,
        _ => l10n.anniversaryYearsTitle(years),
      },
      body: switch (years) {
        0 => l10n.anniversaryHundredDaysBody(title),
        1 => l10n.anniversaryOneYearBody(
          title,
          l10n.anniversaryMonth('${book.dongSince.toLocal().month}'),
        ),
        _ => l10n.anniversaryYearsBody(title),
      },
      route: '/book/${book.id}',
    );
  }

  static int _longestWaitingFirst(_Milestone a, _Milestone b) {
    final since = a.book.dongSince.compareTo(b.book.dongSince);
    return since != 0 ? since : a.book.id.compareTo(b.book.id);
  }

  static String _short(String title) {
    final characters = title.characters;
    if (characters.length <= titleLength) return title;
    return '${characters.take(titleLength).toString().trimRight()}…';
  }

  static String _date(DateTime day) =>
      '${day.year}-${'${day.month}'.padLeft(2, '0')}-'
      '${'${day.day}'.padLeft(2, '0')}';

  static int? _unknown() => null;
}
