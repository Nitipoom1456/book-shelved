import 'dart:async';

import 'package:book_shelved/core/sound/gong.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsState extends Equatable {
  const new({required this.soundOn});

  final bool soundOn;

  @override
  List<Object?> get props => [soundOn];
}

class SettingsCubit extends Cubit<SettingsState> {
  new(this._gong) : super(SettingsState(soundOn: _gong.soundOn)) {
    _subscription = _gong.watchSoundOn().listen(
      (on) => emit(SettingsState(soundOn: on)),
    );
  }

  final Gong _gong;
  late final StreamSubscription<bool> _subscription;

  Future<void> setSoundOn({required bool on}) => _gong.setSoundOn(on: on);

  Future<void> hearGong() => _gong.play();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
