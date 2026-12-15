import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/notifications/reminder_planner.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 15, 12);

Reminder _reminder(
  String id,
  DateTime due, {
  ReminderKind kind = ReminderKind.anniversary,
}) => Reminder(
  id: id,
  kind: kind,
  due: due,
  title: id,
  body: id,
  route: '/book/$id',
);

DateTime _day(int offset, [int hour = 19]) =>
    DateTime(_now.year, _now.month, _now.day + offset, hour);

List<String> _ids(List<Reminder> plan) => [for (final r in plan) r.id];

void main() {
  group('quiet hours', () {
    test('moves late evening to 09:00 the next day', () {
      expect(
        ReminderPlanner.outOfQuietHours(DateTime(2026, 12, 20, 23, 30)),
        DateTime(2026, 12, 21, 9),
      );
      expect(
        ReminderPlanner.outOfQuietHours(DateTime(2026, 12, 20, 22)),
        DateTime(2026, 12, 21, 9),
      );
    });

    test('moves the small hours to 09:00 the same day', () {
      expect(
        ReminderPlanner.outOfQuietHours(DateTime(2026, 12, 20, 3)),
        DateTime(2026, 12, 20, 9),
      );
    });

    test('leaves the rest of the day alone', () {
      for (final due in [
        DateTime(2026, 12, 20, 8),
        DateTime(2026, 12, 20, 21, 59),
      ]) {
        expect(ReminderPlanner.outOfQuietHours(due), due);
      }
    });

    test('a shifted reminder still counts against the next day', () {
      final plan = ReminderPlanner.plan(
        candidates: [
          _reminder('late', _day(1, 23), kind: ReminderKind.wrapped),
          _reminder('next', _day(2)),
        ],
        now: _now,
        history: const [],
      );

      expect(_ids(plan), ['late']);
      expect(plan.single.due, _day(2, 9));
    });
  });

  group('one a day', () {
    test('keeps Wrapped over an anniversary over a monthly summary', () {
      final plan = ReminderPlanner.plan(
        candidates: [
          _reminder('monthly', _day(1, 9), kind: ReminderKind.monthly),
          _reminder('anniversary', _day(1)),
          _reminder('wrapped', _day(1, 10), kind: ReminderKind.wrapped),
          _reminder('monthly-2', _day(2, 9), kind: ReminderKind.monthly),
          _reminder('anniversary-2', _day(2)),
        ],
        now: _now,
        history: const [],
      );

      expect(_ids(plan), ['wrapped', 'anniversary-2']);
    });

    test('keeps the earlier of two of the same kind', () {
      final plan = ReminderPlanner.plan(
        candidates: [_reminder('b', _day(1)), _reminder('a', _day(1, 10))],
        now: _now,
        history: const [],
      );

      expect(_ids(plan), ['a']);
    });

    test('skips a day that already had a notification', () {
      final plan = ReminderPlanner.plan(
        candidates: [_reminder('later today', _day(0))],
        now: _now,
        history: [Delivery(id: 'this morning', at: _day(0, 9))],
      );

      expect(plan, isEmpty);
    });
  });

  group('four a week', () {
    test('never puts more than four in any seven days', () {
      final plan = ReminderPlanner.plan(
        candidates: [for (var d = 1; d <= 14; d++) _reminder('d$d', _day(d))],
        now: _now,
        history: const [],
      );

      for (final r in plan) {
        final week = plan.where(
          (o) => !o.due.isBefore(r.due) && o.due.difference(r.due).inDays < 7,
        );
        expect(week.length, lessThanOrEqualTo(4), reason: '${r.due}');
      }
      expect(_ids(plan), ['d1', 'd2', 'd3', 'd4', 'd8', 'd9', 'd10', 'd11']);
    });

    test('drops the least important when a week is full', () {
      final plan = ReminderPlanner.plan(
        candidates: [
          for (var d = 1; d <= 4; d++)
            _reminder('m$d', _day(d), kind: ReminderKind.monthly),
          _reminder('wrapped', _day(5), kind: ReminderKind.wrapped),
        ],
        now: _now,
        history: const [],
      );

      expect(_ids(plan), ['m1', 'm2', 'm3', 'wrapped']);
    });

    test('counts what was already delivered', () {
      final plan = ReminderPlanner.plan(
        candidates: [_reminder('a', _day(1)), _reminder('b', _day(2))],
        now: _now,
        history: [
          for (var d = 3; d >= 1; d--)
            Delivery(id: 'past$d', at: _day(-d), opened: true),
        ],
      );

      expect(_ids(plan), ['a']);
    });
  });

  group('back-off', () {
    final unopened = [
      for (var d = 9; d >= 7; d--) Delivery(id: 'past$d', at: _day(-d)),
    ];
    final daily = [for (var d = 1; d <= 6; d++) _reminder('d$d', _day(d * 2))];

    test('skips every other one after three unopened in a row', () {
      final plan = ReminderPlanner.plan(
        candidates: daily,
        now: _now,
        history: unopened,
      );

      expect(_ids(plan), ['d2', 'd4', 'd6']);
    });

    test('goes back to normal once one is opened', () {
      final plan = ReminderPlanner.plan(
        candidates: daily,
        now: _now,
        history: [
          ...unopened,
          Delivery(id: 'opened', at: _day(-6), opened: true),
        ],
      );

      expect(_ids(plan).take(3), ['d1', 'd2', 'd3']);
    });

    test('keeps skipping the same ones as time passes', () {
      final later = _day(3);

      final plan = ReminderPlanner.plan(
        candidates: daily,
        now: later,
        history: unopened,
      );

      expect(_ids(plan), ['d2', 'd4', 'd6']);
    });
  });

  group('rebuilding', () {
    test('delivers the same sequence however often it rebuilds', () {
      final candidates = [
        for (var d = 1; d <= 20; d++)
          _reminder(
            'r$d',
            _day(d, d.isEven ? 23 : 19),
            kind: ReminderKind.values[d % 3],
          ),
      ];
      final first = ReminderPlanner.plan(
        candidates: candidates,
        now: _now,
        history: const [],
      );

      final history = <Delivery>[];
      var now = _now;
      final delivered = <String>[];
      while (true) {
        final plan = ReminderPlanner.plan(
          candidates: candidates,
          now: now,
          history: history,
        );
        if (plan.isEmpty) break;
        final next = plan.first;
        delivered.add(next.id);
        history.add(Delivery(id: next.id, at: next.due, opened: true));
        now = next.due.add(const Duration(minutes: 1));
      }

      expect(delivered, _ids(first));
    });

    test('never reschedules what was delivered', () {
      final plan = ReminderPlanner.plan(
        candidates: [_reminder('done', _day(1))],
        now: _now,
        history: [Delivery(id: 'done', at: _day(-1))],
      );

      expect(plan, isEmpty);
    });
  });

  group('window', () {
    test('schedules only the next 30 days', () {
      final plan = ReminderPlanner.plan(
        candidates: [_reminder('in', _day(29)), _reminder('out', _day(31))],
        now: _now,
        history: const [],
      );

      expect(_ids(plan), ['in']);
    });

    test('stays far below the iOS limit of 64 pending', () {
      final plan = ReminderPlanner.plan(
        candidates: [
          for (var d = 0; d < 400; d++) _reminder('r$d', _day(d ~/ 10 + 1)),
        ],
        now: _now,
        history: const [],
      );

      expect(plan.length, lessThanOrEqualTo(ReminderPlanner.maxPending));
      expect(plan.length, lessThanOrEqualTo(30));
    });

    test('drops past reminders and turned-off kinds', () {
      final plan = ReminderPlanner.plan(
        candidates: [
          _reminder('past', _day(-1)),
          _reminder('monthly', _day(1), kind: ReminderKind.monthly),
          _reminder('anniversary', _day(2)),
        ],
        now: _now,
        history: const [],
        enabled: {ReminderKind.anniversary},
      );

      expect(_ids(plan), ['anniversary']);
    });
  });
}
