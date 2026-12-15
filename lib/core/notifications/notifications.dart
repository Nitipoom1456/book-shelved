import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:equatable/equatable.dart';

enum NotificationAccess { notAsked, later, denied, allowed }

class NotificationSettings extends Equatable {
  const new({
    this.access = NotificationAccess.notAsked,
    this.enabled = const {...ReminderKind.values},
  });

  final NotificationAccess access;
  final Set<ReminderKind> enabled;

  bool get allowed => access == NotificationAccess.allowed;

  @override
  List<Object?> get props => [access, enabled];
}

abstract base class Notifications {
  NotificationSettings get settings;

  Stream<NotificationSettings> watchSettings();

  Future<bool> shouldAsk();

  Future<void> allow();

  Future<void> notNow();

  Future<void> openPhoneSettings();

  Future<void> setEnabled(ReminderKind kind, {required bool on});

  Stream<String> get taps;

  Future<String?> takeLaunchRoute();

  Future<void> refresh();
}
