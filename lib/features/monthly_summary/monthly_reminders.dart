import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/notifications/reminder_planner.dart';
import 'package:book_shelved/features/monthly_summary/monthly_copy.dart';
import 'package:book_shelved/features/monthly_summary/monthly_stats.dart';

final class MonthlyReminders implements ReminderSource {
  new(this._books, {int? Function()? usualHour, this._now = DateTime.now})
    : _usualHour = usualHour ?? _unknown;

  static const Set<BookStatus> libraryStatuses = {
    BookStatus.dong,
    BookStatus.reading,
    BookStatus.finished,
    BookStatus.dnf,
  };

  final BookRepository _books;
  final int? Function() _usualHour;
  final DateTime Function() _now;

  static String key(DateTime month) =>
      '${month.year}-${'${month.month}'.padLeft(2, '0')}';

  static DateTime? parse(String key) {
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(key);
    if (match == null) return null;
    final month = int.parse(match.group(2)!);
    if (month < 1 || month > 12) return null;
    return DateTime(int.parse(match.group(1)!), month);
  }

  @override
  ReminderKind get kind => ReminderKind.monthly;

  @override
  Future<List<Reminder>> candidates({
    required DateTime from,
    required DateTime until,
    required AppLocalizations l10n,
  }) async {
    final hour = _deliveryHour();
    final dues = [
      for (
        var due = DateTime(from.year, from.month, 1, hour);
        !due.isAfter(until);
        due = DateTime(due.year, due.month + 1, 1, hour)
      )
        if (due.isAfter(from)) due,
    ];
    if (dues.isEmpty) return const [];
    final books = await _books.booksWithStatus(libraryStatuses);
    return [
      for (final due in dues)
        if (MonthlyStats.of(DateTime(due.year, due.month - 1), books, _now)
            case final stats when stats.active)
          Reminder(
            id: 'monthly:${key(stats.month)}',
            kind: ReminderKind.monthly,
            due: due,
            title: l10n.monthlyTitleOf(stats),
            body: l10n.monthlyBodyOf(stats),
            route: '/month/${key(stats.month)}',
          ),
    ];
  }

  int _deliveryHour() {
    final usual = _usualHour();
    if (usual == null ||
        usual < ReminderPlanner.resumeHour ||
        usual >= ReminderPlanner.quietFromHour) {
      return ReminderPlanner.resumeHour;
    }
    return usual;
  }

  static int? _unknown() => null;
}
