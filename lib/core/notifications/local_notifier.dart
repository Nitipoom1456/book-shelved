import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:equatable/equatable.dart';
import 'package:timezone/timezone.dart' as tz;

class ScheduledNotification extends Equatable {
  const new({
    required this.id,
    required this.kind,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final ReminderKind kind;
  final tz.TZDateTime at;
  final String title;
  final String body;
  final String payload;

  @override
  List<Object?> get props => [id, kind, at, title, body, payload];
}

abstract interface class LocalNotifier {
  Future<String?> initialize({required void Function(String? payload) onTap});

  Future<bool> areEnabled();

  Future<bool> requestPermission();

  Future<void> openSettings();

  Future<String> timezone();

  Future<void> replaceAll(
    List<ScheduledNotification> notifications,
    AppLocalizations l10n,
  );
}
