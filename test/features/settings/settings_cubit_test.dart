import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/features/settings/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late FakeGong gong;
  late FakeNotifications notifications;
  late FakeTilt tilt;

  const allowed = NotificationSettings(access: NotificationAccess.allowed);

  setUp(() {
    gong = FakeGong();
    notifications = FakeNotifications();
    tilt = FakeTilt();
  });

  test('starts with the stored settings', () {
    gong.soundOn = false;

    expect(
      SettingsCubit(gong, notifications, tilt).state,
      const SettingsState(soundOn: false, notifications: allowed),
    );
  });

  blocTest<SettingsCubit, SettingsState>(
    'turns the gong sound off',
    build: () => SettingsCubit(gong, notifications, tilt),
    act: (cubit) => cubit.setSoundOn(on: false),
    expect: () => [const SettingsState(soundOn: false, notifications: allowed)],
  );

  blocTest<SettingsCubit, SettingsState>(
    'plays the gong on request, even with the sound off',
    build: () => SettingsCubit(gong..soundOn = false, notifications, tilt),
    act: (cubit) => cubit.hearGong(),
    verify: (_) => expect(gong.plays, 1),
  );

  blocTest<SettingsCubit, SettingsState>(
    'turns one type of reminder off',
    build: () => SettingsCubit(gong, notifications, tilt),
    act: (cubit) => cubit.setReminder(ReminderKind.monthly, on: false),
    expect: () => [
      const SettingsState(
        soundOn: true,
        notifications: NotificationSettings(
          access: NotificationAccess.allowed,
          enabled: {ReminderKind.wrapped, ReminderKind.anniversary},
        ),
      ),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'turns notifications on after Not now',
    build: () => SettingsCubit(
      gong,
      notifications
        ..settings = const NotificationSettings(
          access: NotificationAccess.later,
        ),
      tilt,
    ),
    act: (cubit) => cubit.turnOnNotifications(),
    expect: () => [const SettingsState(soundOn: true, notifications: allowed)],
    verify: (_) => expect(notifications.permissionRequests, 1),
  );

  blocTest<SettingsCubit, SettingsState>(
    'opens the phone settings when the phone blocks them',
    build: () => SettingsCubit(gong, notifications, tilt),
    act: (cubit) => cubit.openPhoneSettings(),
    verify: (_) => expect(notifications.settingsOpened, 1),
  );

  blocTest<SettingsCubit, SettingsState>(
    'turns tilt to turn the pile off',
    build: () => SettingsCubit(gong, notifications, tilt),
    act: (cubit) => cubit.setTiltOn(on: false),
    expect: () => [
      const SettingsState(soundOn: true, notifications: allowed, tiltOn: false),
    ],
    verify: (_) => expect(tilt.tiltOn, isFalse),
  );
}
