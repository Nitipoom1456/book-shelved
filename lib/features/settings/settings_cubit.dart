import 'dart:async';

import 'package:book_shelved/core/motion/tilt.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsState extends Equatable {
  const new({
    required this.soundOn,
    this.notifications = const NotificationSettings(),
    this.tiltOn = true,
  });

  final bool soundOn;
  final NotificationSettings notifications;
  final bool tiltOn;

  SettingsState copyWith({
    bool? soundOn,
    NotificationSettings? notifications,
    bool? tiltOn,
  }) => SettingsState(
    soundOn: soundOn ?? this.soundOn,
    notifications: notifications ?? this.notifications,
    tiltOn: tiltOn ?? this.tiltOn,
  );

  @override
  List<Object?> get props => [soundOn, notifications, tiltOn];
}

class SettingsCubit extends Cubit<SettingsState> {
  new(this._gong, this._notifications, this._tilt)
    : super(
        SettingsState(
          soundOn: _gong.soundOn,
          notifications: _notifications.settings,
          tiltOn: _tilt.tiltOn,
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
      _tilt
          .watchTiltOn()
          .skip(1)
          .listen((on) => emit(state.copyWith(tiltOn: on))),
    ];
  }

  final Gong _gong;
  final Notifications _notifications;
  final Tilt _tilt;
  late final List<StreamSubscription<Object?>> _subscriptions;

  Future<void> setSoundOn({required bool on}) => _gong.setSoundOn(on: on);

  Future<void> hearGong() => _gong.play();

  Future<void> setTiltOn({required bool on}) => _tilt.setTiltOn(on: on);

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
