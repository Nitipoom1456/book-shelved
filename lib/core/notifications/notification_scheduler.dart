import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/local_notifier.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/notifications/reminder_planner.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final class NotificationScheduler extends Notifications {
  new({
    required this._notifier,
    required this._prefs,
    required this._sources,
    required this._libraryChanges,
    this._now = DateTime.now,
    Locale Function()? locale,
  }) : _locale = locale ?? _deviceLocale {
    tz_data.initializeTimeZones();
  }

  static const _accessKey = 'notifications_access';
  static const _offKey = 'notifications_off';
  static const _pendingKey = 'notifications_pending';
  static const _historyKey = 'notifications_history';
  static const _openedKey = 'notifications_opened';
  static const _opensKey = 'notifications_opens';
  static const Set<String> _keys = {
    _accessKey,
    _offKey,
    _pendingKey,
    _historyKey,
    _openedKey,
    _opensKey,
  };
  static const _historyLength = 10;
  static const _opensLength = 14;
  static const _opensKnownAfter = 5;

  static Future<SharedPreferencesWithCache> preferences() =>
      SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(allowList: _keys),
      );

  final LocalNotifier _notifier;
  final SharedPreferencesWithCache _prefs;
  final List<ReminderSource> _sources;
  final Stream<void> _libraryChanges;
  final DateTime Function() _now;
  final Locale Function() _locale;
  final _settings = StreamController<NotificationSettings>.broadcast();
  final _taps = StreamController<String>.broadcast();
  final _started = Completer<void>();
  StreamSubscription<void>? _changes;
  AppLifecycleListener? _lifecycle;
  Future<void> _queue = Future.value();
  tz.Location _location = tz.UTC;
  String? _launchRoute;

  Future<void> start() async {
    try {
      final launch = await _notifier.initialize(onTap: _tapped);
      if (launch != null) _launchRoute = await _open(launch);
      await refresh();
      _changes = _libraryChanges.listen((_) => unawaited(rebuild()));
      _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    } finally {
      _started.complete();
    }
  }

  Future<void> close() async {
    await _changes?.cancel();
    _lifecycle?.dispose();
    await _settings.close();
    await _taps.close();
  }

  @override
  NotificationSettings get settings => NotificationSettings(
    access:
        NotificationAccess.values.asNameMap()[_prefs.getString(_accessKey)] ??
        NotificationAccess.notAsked,
    enabled: {
      for (final kind in ReminderKind.values)
        if (!(_prefs.getStringList(_offKey) ?? const []).contains(kind.name))
          kind,
    },
  );

  @override
  Stream<NotificationSettings> watchSettings() =>
      watchValue(() => settings, _settings.stream);

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<String?> takeLaunchRoute() async {
    await _started.future;
    final route = _launchRoute;
    _launchRoute = null;
    return route;
  }

  @override
  Future<bool> shouldAsk() async {
    await _started.future;
    return settings.access == NotificationAccess.notAsked;
  }

  @override
  Future<void> allow() async {
    final granted = await _notifier.requestPermission();
    await _setAccess(
      granted ? NotificationAccess.allowed : NotificationAccess.denied,
    );
    await rebuild();
  }

  @override
  Future<void> notNow() => _setAccess(NotificationAccess.later);

  @override
  Future<void> openPhoneSettings() => _notifier.openSettings();

  @override
  Future<void> setEnabled(ReminderKind kind, {required bool on}) async {
    final off = {...?_prefs.getStringList(_offKey)};
    on ? off.remove(kind.name) : off.add(kind.name);
    await _prefs.setStringList(_offKey, off.toList()..sort());
    _settings.add(settings);
    await rebuild();
  }

  @override
  Future<void> refresh() async {
    _location = tz.getLocation(await _notifier.timezone());
    await _recordOpen(tz.TZDateTime.from(_now(), _location));
    final enabled = await _notifier.areEnabled();
    final stored = settings.access;
    final access = switch (stored) {
      NotificationAccess.denied when enabled => NotificationAccess.allowed,
      NotificationAccess.allowed when !enabled => NotificationAccess.denied,
      _ => stored,
    };
    if (access != stored) await _setAccess(access);
    await rebuild();
  }

  int? usualOpenHour() {
    final hours = [
      for (final open in _prefs.getStringList(_opensKey) ?? const <String>[])
        ?int.tryParse(open.split(':').last),
    ];
    if (hours.length < _opensKnownAfter) return null;
    final counts = <int, int>{};
    for (final hour in hours) {
      counts[hour] = (counts[hour] ?? 0) + 1;
    }
    return hours.reversed.reduce((a, b) => counts[b]! > counts[a]! ? b : a);
  }

  Future<void> _recordOpen(tz.TZDateTime now) async {
    final opens = _prefs.getStringList(_opensKey) ?? const <String>[];
    final last = int.tryParse(opens.lastOrNull?.split(':').first ?? '');
    final at = now.millisecondsSinceEpoch;
    if (last != null && at - last < Duration.millisecondsPerHour) return;
    final next = [...opens, '$at:${now.hour}'];
    await _prefs.setStringList(
      _opensKey,
      next.sublist(next.length > _opensLength ? next.length - _opensLength : 0),
    );
  }

  Future<void> rebuild() => _queue = _queue.then((_) => _rebuild());

  Future<void> _rebuild() async {
    final now = tz.TZDateTime.from(_now(), _location);
    final history = await _absorbDelivered(now);
    final l10n = lookupAppLocalizations(_locale());
    if (!settings.allowed) {
      await _schedule(const [], l10n);
      return;
    }
    final wallNow = _wall(now);
    final wallHistory = [
      for (final d in history)
        Delivery(
          id: d.id,
          at: _wall(tz.TZDateTime.from(d.at, _location)),
          opened: d.opened,
        ),
    ];
    final since = wallHistory.isEmpty
        ? wallNow
        : wallHistory.map((d) => d.at).reduce((a, b) => a.isAfter(b) ? a : b);
    final until = wallNow.add(ReminderPlanner.window);
    final candidates = [
      for (final source in _sources)
        if (settings.enabled.contains(source.kind))
          ...await source.candidates(from: since, until: until, l10n: l10n),
    ];
    final plan = ReminderPlanner.plan(
      candidates: candidates,
      now: wallNow,
      history: wallHistory,
      enabled: settings.enabled,
    );
    await _schedule(plan, l10n);
  }

  Future<void> _schedule(List<Reminder> plan, AppLocalizations l10n) async {
    final notifications = [
      for (final (index, reminder) in plan.indexed)
        ScheduledNotification(
          id: index,
          kind: reminder.kind,
          at: zoned(reminder.due, _location),
          title: reminder.title,
          body: reminder.body,
          payload: jsonEncode({'id': reminder.id, 'route': reminder.route}),
        ),
    ];
    await _notifier.replaceAll(notifications, l10n);
    await _prefs.setString(
      _pendingKey,
      jsonEncode([
        for (final n in notifications)
          {
            'id': (jsonDecode(n.payload) as Map<String, Object?>)['id'],
            'at': n.at.toUtc().millisecondsSinceEpoch,
          },
      ]),
    );
  }

  Future<List<Delivery>> _absorbDelivered(tz.TZDateTime now) async {
    final opened = {...?_prefs.getStringList(_openedKey)};
    final history = [
      ..._decode(_historyKey),
      for (final pending in _decode(_pendingKey))
        if (!pending.at.isAfter(now)) pending,
    ]..sort((a, b) => a.at.compareTo(b.at));
    final kept = [
      for (final d in history.skip(
        history.length > _historyLength ? history.length - _historyLength : 0,
      ))
        Delivery(id: d.id, at: d.at, opened: opened.contains(d.id)),
    ];
    await _prefs.setString(
      _historyKey,
      jsonEncode([
        for (final d in kept)
          {'id': d.id, 'at': d.at.toUtc().millisecondsSinceEpoch},
      ]),
    );
    await _prefs.setStringList(_openedKey, [
      for (final d in kept)
        if (d.opened) d.id,
      ...opened.where((id) => !kept.any((d) => d.id == id)),
    ]);
    return kept;
  }

  List<Delivery> _decode(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return const [];
    return [
      for (final entry in jsonDecode(raw) as List<Object?>)
        if (entry case {'id': final String id, 'at': final int at})
          Delivery(
            id: id,
            at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
          ),
    ];
  }

  Future<void> _tapped(String? payload) async {
    if (payload == null) return;
    final route = await _open(payload);
    if (route != null) _taps.add(route);
  }

  Future<String?> _open(String payload) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(payload);
    } on FormatException {
      return null;
    }
    if (decoded case {'id': final String id, 'route': final String route}) {
      await _prefs.setStringList(_openedKey, [
        ...{...?_prefs.getStringList(_openedKey), id},
      ]);
      return route;
    }
    return null;
  }

  Future<void> _setAccess(NotificationAccess access) async {
    await _prefs.setString(_accessKey, access.name);
    _settings.add(settings);
  }

  static DateTime _wall(tz.TZDateTime at) =>
      DateTime(at.year, at.month, at.day, at.hour, at.minute, at.second);

  static tz.TZDateTime zoned(DateTime wall, tz.Location location) =>
      tz.TZDateTime(
        location,
        wall.year,
        wall.month,
        wall.day,
        wall.hour,
        wall.minute,
      );

  static Locale _deviceLocale() {
    final device = PlatformDispatcher.instance.locale;
    return AppLocalizations.supportedLocales.firstWhere(
      (supported) => supported.languageCode == device.languageCode,
      orElse: () => const Locale('en'),
    );
  }
}
