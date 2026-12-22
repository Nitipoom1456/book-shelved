import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';

final class WrappedReminders implements ReminderSource {
  new(
    this._books, {
    this._now = DateTime.now,
    this._forced = WrappedSeason.forcedByFlag,
  });

  static const hour = 10;
  static const forcedDelay = Duration(minutes: 1);

  final BookRepository _books;
  final DateTime Function() _now;
  final bool _forced;

  @override
  ReminderKind get kind => ReminderKind.monthly;

  @override
  Future<List<Reminder>> candidates({
    required DateTime from,
    required DateTime until,
    required AppLocalizations l10n,
  }) async {
    final dues = _forced
        ? [_now().add(forcedDelay)]
        : [
            for (var year = from.year; year <= until.year; year++)
              if (DateTime(year, DateTime.december, 1, hour) case final due
                  when due.isAfter(from) && !due.isAfter(until))
                due,
          ];
    if (dues.isEmpty) return const [];
    final books = await _books.booksWithStatus(
      MonthlyReminders.libraryStatuses,
    );
    return [
      for (final due in dues)
        if (WrappedStats.of(due.year, books, () => due).slides.lastOrNull
            case FinishedVsAddedSlide(:final finished, :final added))
          Reminder(
            id: 'wrapped:${due.year}',
            kind: ReminderKind.wrapped,
            due: due,
            title: l10n.wrappedReminderTitle('${due.year}'),
            body: l10n.wrappedReminderBody(finished, added),
            route: '/wrapped/${due.year}',
          ),
    ];
  }
}
