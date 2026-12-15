import 'dart:async';

import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsState extends Equatable {
  const new({
    required this.soundOn,
    this.notifications = const NotificationSettings(),
  });

  final bool soundOn;
  final NotificationSettings notifications;

  SettingsState copyWith({
    bool? soundOn,
    NotificationSettings? notifications,
  }) => SettingsState(
    soundOn: soundOn ?? this.soundOn,
    notifications: notifications ?? this.notifications,
  );

  @override
  List<Object?> get props => [soundOn, notifications];
}

class SettingsCubit extends Cubit<SettingsState> {
  new(this._gong, this._notifications)
    : super(
        SettingsState(
          soundOn: _gong.soundOn,
          notifications: _notifications.settings,
        ),
      ) {
    _subscriptions = [
      _gong
          .watchSoundOn()
          .skip(1)
          .listen((on) => emit(state.copyWith(soundOn: on))),
      _notifications
          .watchSettings()
          .skip(1)
          .listen((settings) => emit(state.copyWith(notifications: settings))),
    ];
  }

  final Gong _gong;
  final Notifications _notifications;
  late final List<StreamSubscription<Object?>> _subscriptions;

  Future<void> setSoundOn({required bool on}) => _gong.setSoundOn(on: on);

  Future<void> hearGong() => _gong.play();

  Future<void> setReminder(ReminderKind kind, {required bool on}) =>
      _notifications.setEnabled(kind, on: on);

  Future<void> turnOnNotifications() => _notifications.allow();

  Future<void> openPhoneSettings() => _notifications.openPhoneSettings();

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    await super.close();
  }
}
