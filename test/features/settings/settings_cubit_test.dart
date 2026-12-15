import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/features/settings/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late FakeGong gong;

  setUp(() => gong = FakeGong());

  test('starts with the stored sound setting', () {
    gong.soundOn = false;

    expect(SettingsCubit(gong).state, const SettingsState(soundOn: false));
  });

  blocTest<SettingsCubit, SettingsState>(
    'turns the gong sound off',
    build: () => SettingsCubit(gong),
    act: (cubit) => cubit.setSoundOn(on: false),
    expect: () => [const SettingsState(soundOn: false)],
  );

  blocTest<SettingsCubit, SettingsState>(
    'plays the gong on request, even with the sound off',
    build: () => SettingsCubit(gong..soundOn = false),
    act: (cubit) => cubit.hearGong(),
    verify: (_) => expect(gong.plays, 1),
  );
}
