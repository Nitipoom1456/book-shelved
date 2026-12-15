import 'package:app_settings/app_settings.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/local_notifier.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

final class PluginLocalNotifier implements LocalNotifier {
  new([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _icon = 'ic_launcher_monochrome';
  static const _iosSound = 'gong.caf';
  static const _androidSound = RawResourceAndroidNotificationSound('gong');

  final FlutterLocalNotificationsPlugin _plugin;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<String?> initialize({
    required void Function(String? payload) onTap,
  }) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp ?? false
        ? launch?.notificationResponse?.payload
        : null;
  }

  @override
  Future<bool> areEnabled() async {
    final android = _android;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = await _ios?.checkPermissions();
    return ios?.isEnabled ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _android;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> openSettings() =>
      AppSettings.openAppSettings(type: AppSettingsType.notification);

  @override
  Future<String> timezone() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  @override
  Future<void> replaceAll(
    List<ScheduledNotification> notifications,
    AppLocalizations l10n,
  ) async {
    await _plugin.cancelAll();
    for (final notification in notifications) {
      await _plugin.zonedSchedule(
        id: notification.id,
        title: notification.title,
        body: notification.body,
        scheduledDate: notification.at,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            notification.kind.name,
            _channelName(notification.kind, l10n),
            sound: _androidSound,
          ),
          iOS: const DarwinNotificationDetails(sound: _iosSound),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: notification.payload,
      );
    }
  }

  static String _channelName(ReminderKind kind, AppLocalizations l10n) =>
      switch (kind) {
        ReminderKind.anniversary => l10n.notificationsAnniversaries,
        ReminderKind.monthly => l10n.notificationsMonthly,
        ReminderKind.wrapped => l10n.notificationsWrapped,
      };
}
