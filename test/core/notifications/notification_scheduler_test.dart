import 'dart:async';
import 'dart:convert';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/anniversary_reminders.dart';
import 'package:book_shelved/core/notifications/local_notifier.dart';
import 'package:book_shelved/core/notifications/notification_scheduler.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakeNotifier implements LocalNotifier {
  bool enabled = false;
  bool grants = true;
  String zone = 'Asia/Bangkok';
  String? launchPayload;
  int permissionRequests = 0;
  int settingsOpened = 0;
  void Function(String? payload)? onTap;
  List<ScheduledNotification> scheduled = [];

  @override
  Future<String?> initialize({
    required void Function(String? payload) onTap,
  }) async {
    this.onTap = onTap;
    return launchPayload;
  }

  @override
  Future<bool> areEnabled() async => enabled;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    enabled = grants;
    return grants;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<String> timezone() async => zone;

  @override
  Future<void> replaceAll(
    List<ScheduledNotification> notifications,
    AppLocalizations l10n,
  ) async => scheduled = notifications;
}

class _Source implements ReminderSource {
  new(this.kind, this.reminders);

  @override
  final ReminderKind kind;
  final List<Reminder> reminders;

  @override
  Future<List<Reminder>> candidates({
    required DateTime from,
    required DateTime until,
    required AppLocalizations l10n,
  }) async => reminders;
}

Reminder _reminder(String id, DateTime due, {ReminderKind? kind}) => Reminder(
  id: id,
  kind: kind ?? ReminderKind.anniversary,
  due: due,
  title: 'Title $id',
  body: 'Body $id',
  route: '/book/$id',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeNotifier notifier;
  late StreamController<void> library;
  late DateTime now;
  final schedulers = <NotificationScheduler>[];

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    notifier = _FakeNotifier();
    library = StreamController<void>.broadcast();
    now = DateTime.utc(2026, 12, 15, 5);
  });

  tearDown(() async {
    for (final scheduler in schedulers) {
      await scheduler.close();
    }
    schedulers.clear();
    await library.close();
  });

  Future<NotificationScheduler> start({
    List<ReminderSource> sources = const [],
    bool allowed = false,
  }) async {
    final scheduler = NotificationScheduler(
      notifier: notifier,
      prefs: await NotificationScheduler.preferences(),
      sources: sources,
      libraryChanges: library.stream,
      now: () => now,
      locale: () => const Locale('en'),
    );
    schedulers.add(scheduler);
    await scheduler.start();
    if (allowed) await scheduler.allow();
    return scheduler;
  }

  group('permission', () {
    test('asks on first launch when notifications are off', () async {
      final scheduler = await start();

      expect(await scheduler.shouldAsk(), isTrue);
      expect(notifier.permissionRequests, 0);
    });

    test('asks even when the phone already allows them', () async {
      notifier.enabled = true;
      final scheduler = await start(
        sources: [
          _Source(ReminderKind.anniversary, [
            _reminder('a', DateTime(2026, 12, 16, 19)),
          ]),
        ],
      );

      expect(await scheduler.shouldAsk(), isTrue);
      expect(notifier.scheduled, isEmpty);
    });

    test('Not now holds when the phone allows them', () async {
      notifier.enabled = true;
      final scheduler = await start();

      await scheduler.notNow();
      await scheduler.refresh();

      expect(scheduler.settings.access, NotificationAccess.later);
    });

    test('Turn on shows the system dialog once and remembers', () async {
      final scheduler = await start();

      await scheduler.allow();

      expect(notifier.permissionRequests, 1);
      expect(scheduler.settings.access, NotificationAccess.allowed);
      expect(await scheduler.shouldAsk(), isFalse);
    });

    test('a refused dialog leaves notifications denied', () async {
      notifier.grants = false;
      final scheduler = await start();

      await scheduler.allow();

      expect(scheduler.settings.access, NotificationAccess.denied);
    });

    test('Not now is final', () async {
      final scheduler = await start();

      await scheduler.notNow();

      expect(scheduler.settings.access, NotificationAccess.later);
      expect(await scheduler.shouldAsk(), isFalse);
      expect(notifier.permissionRequests, 0);
    });

    test('turning them off in the phone reads as denied on resume', () async {
      notifier.enabled = true;
      final scheduler = await start();
      await scheduler.allow();

      notifier.enabled = false;
      await scheduler.refresh();

      expect(scheduler.settings.access, NotificationAccess.denied);
    });

    test('turning them on in the phone reads as allowed on resume', () async {
      notifier.grants = false;
      final scheduler = await start();
      await scheduler.allow();

      notifier.enabled = true;
      await scheduler.refresh();

      expect(scheduler.settings.access, NotificationAccess.allowed);
    });

    test('opens the phone settings', () async {
      final scheduler = await start();

      await scheduler.openPhoneSettings();

      expect(notifier.settingsOpened, 1);
    });
  });

  group('scheduling', () {
    test('schedules nothing until notifications are allowed', () async {
      await start(
        sources: [
          _Source(ReminderKind.anniversary, [
            _reminder('a', DateTime(2026, 12, 16, 19)),
          ]),
        ],
      );

      expect(notifier.scheduled, isEmpty);
    });

    test('schedules the plan in the local timezone', () async {
      await start(
        allowed: true,
        sources: [
          _Source(ReminderKind.anniversary, [
            _reminder('late', DateTime(2026, 12, 16, 23)),
          ]),
        ],
      );

      final scheduled = notifier.scheduled.single;
      expect(scheduled.at.location.name, 'Asia/Bangkok');
      expect(
        [scheduled.at.year, scheduled.at.month, scheduled.at.day],
        [2026, 12, 17],
      );
      expect(scheduled.at.hour, 9);
      expect(scheduled.title, 'Title late');
      expect(jsonDecode(scheduled.payload), {
        'id': 'late',
        'route': '/book/late',
      });
    });

    test('moves to the new timezone on resume, across DST', () async {
      final scheduler = await start(
        allowed: true,
        sources: [
          _Source(ReminderKind.anniversary, [
            _reminder('dst', DateTime(2027, 1, 10, 19)),
          ]),
        ],
      );
      expect(notifier.scheduled.single.at.timeZoneOffset.inHours, 7);

      notifier.zone = 'America/New_York';
      await scheduler.refresh();

      final scheduled = notifier.scheduled.single;
      expect(scheduled.at.location.name, 'America/New_York');
      expect(scheduled.at.hour, 19);
      expect(scheduled.at.timeZoneOffset.inHours, -5);
      expect(
        NotificationScheduler.zoned(
          DateTime(2027, 3, 14, 19),
          scheduled.at.location,
        ).timeZoneOffset.inHours,
        -4,
      );
    });

    test('skips a type that is turned off', () async {
      final scheduler = await start(
        allowed: true,
        sources: [
          _Source(ReminderKind.monthly, [
            _reminder('m', DateTime(2027, 1, 1, 9), kind: ReminderKind.monthly),
          ]),
        ],
      );
      expect(notifier.scheduled, hasLength(1));

      await scheduler.setEnabled(ReminderKind.monthly, on: false);

      expect(notifier.scheduled, isEmpty);
      expect(scheduler.settings.enabled, isNot(contains(ReminderKind.monthly)));
    });

    test('rebuilds when books change', () async {
      final reminders = <Reminder>[];
      await start(
        allowed: true,
        sources: [_Source(ReminderKind.anniversary, reminders)],
      );
      expect(notifier.scheduled, isEmpty);

      reminders.add(_reminder('new', DateTime(2026, 12, 20, 19)));
      library.add(null);
      await pumpEventQueue();

      expect(notifier.scheduled, hasLength(1));
    });

    test('a delivered reminder fills its day and is not sent again', () async {
      final scheduler = await start(
        allowed: true,
        sources: [
          _Source(ReminderKind.anniversary, [
            _reminder('morning', DateTime(2026, 12, 16, 10)),
            _reminder('again', DateTime(2026, 12, 16, 10)),
          ]),
        ],
      );
      expect([for (final n in notifier.scheduled) n.id], [0]);

      now = DateTime.utc(2026, 12, 16, 4);
      await scheduler.refresh();

      expect(notifier.scheduled, isEmpty);
    });
  });

  group('taps', () {
    test('a tap opens the route and counts as opened', () async {
      final scheduler = await start(
        allowed: true,
        sources: [
          _Source(ReminderKind.anniversary, [
            for (var d = 16; d <= 30; d += 2)
              _reminder('d$d', DateTime(2026, 12, d, 19)),
          ]),
        ],
      );
      final routes = <String>[];
      scheduler.taps.listen(routes.add);
      final first = notifier.scheduled.first.payload;

      notifier.onTap!(first);
      await pumpEventQueue();

      expect(routes, ['/book/d16']);
    });

    test('three unopened in a row halve the schedule', () async {
      final reminders = [
        for (var d = 16; d <= 40; d += 2)
          _reminder('d$d', DateTime(2026, 12, d, 19)),
      ];
      final scheduler = await start(
        allowed: true,
        sources: [_Source(ReminderKind.anniversary, reminders)],
      );

      now = DateTime.utc(2026, 12, 21, 13);
      await scheduler.refresh();
      final ids = [
        for (final n in notifier.scheduled)
          (jsonDecode(n.payload) as Map<String, Object?>)['id'],
      ];

      expect(ids.take(3), ['d24', 'd28', 'd32']);
    });

    test('opening one keeps the full schedule', () async {
      final reminders = [
        for (var d = 16; d <= 40; d += 2)
          _reminder('d$d', DateTime(2026, 12, d, 19)),
      ];
      final scheduler = await start(
        allowed: true,
        sources: [_Source(ReminderKind.anniversary, reminders)],
      );
      notifier.onTap!(notifier.scheduled[1].payload);
      await pumpEventQueue();

      now = DateTime.utc(2026, 12, 21, 13);
      await scheduler.refresh();
      final ids = [
        for (final n in notifier.scheduled)
          (jsonDecode(n.payload) as Map<String, Object?>)['id'],
      ];

      expect(ids.take(3), ['d22', 'd24', 'd26']);
    });

    test('a notification that launched the app opens its route once', () async {
      notifier.launchPayload = jsonEncode({'id': 'x', 'route': '/book/x'});
      final scheduler = await start();

      expect(await scheduler.takeLaunchRoute(), '/book/x');
      expect(await scheduler.takeLaunchRoute(), isNull);
    });

    test('ignores a payload it did not write', () async {
      final scheduler = await start();
      final routes = <String>[];
      scheduler.taps.listen(routes.add);

      notifier.onTap!('not json');
      await pumpEventQueue();

      expect(routes, isEmpty);
    });
  });

  test('keeps settings across launches', () async {
    final first = await start();
    await first.setEnabled(ReminderKind.wrapped, on: false);
    await first.notNow();

    final second = await start();

    expect(
      second.settings,
      const NotificationSettings(
        access: NotificationAccess.later,
        enabled: {ReminderKind.anniversary, ReminderKind.monthly},
      ),
    );
  });

  group('usual open hour', () {
    Future<void> openAt(NotificationScheduler scheduler, DateTime at) async {
      now = at;
      await scheduler.refresh();
    }

    test('is unknown until the app has been opened five times', () async {
      final scheduler = await start();
      for (var day = 16; day <= 18; day++) {
        await openAt(scheduler, DateTime.utc(2026, 12, day, 13));
      }

      expect(scheduler.usualOpenHour(), isNull);

      await openAt(scheduler, DateTime.utc(2026, 12, 19, 13));

      expect(scheduler.usualOpenHour(), 20);
    });

    test('is the most common local hour, the latest on a tie', () async {
      final scheduler = await start();
      await openAt(scheduler, DateTime.utc(2026, 12, 16, 1));
      await openAt(scheduler, DateTime.utc(2026, 12, 17, 1));
      await openAt(scheduler, DateTime.utc(2026, 12, 18, 5));
      await openAt(scheduler, DateTime.utc(2026, 12, 19, 5));

      expect(scheduler.usualOpenHour(), 12);

      await openAt(scheduler, DateTime.utc(2026, 12, 20, 1));

      expect(scheduler.usualOpenHour(), 8);
    });

    test('counts opens less than an hour apart once', () async {
      final scheduler = await start();
      for (var minute = 10; minute <= 50; minute += 10) {
        await openAt(scheduler, DateTime.utc(2026, 12, 15, 5, minute));
      }

      expect(scheduler.usualOpenHour(), isNull);
    });
  });

  test('drops a pending anniversary once the book goes to the desk', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final books = DriftBookRepository(database);
    final book = await books.addBook(
      NewBook(title: 'Sapiens', purchasedAt: DateTime(2025, 12, 20, 12)),
    );
    await start(sources: [AnniversaryReminders(books)], allowed: true);

    expect(notifier.scheduled.single.title, 'A whole year in the pile');

    await books.changeStatus(book.id, BookStatus.reading);
    library.add(null);
    await pumpEventQueue();

    expect(notifier.scheduled, isEmpty);
  });
}
