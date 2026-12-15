import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AudioGong extends Gong {
  new(this._prefs, this._player);

  static const _soundOnKey = 'gong_sound_on';
  static const _asset = 'audio/gong.m4a';

  static Future<AudioGong> load() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_soundOnKey},
      ),
    );
    return AudioGong(prefs, AudioPlayer(playerId: 'gong'))..preload().ignore();
  }

  final SharedPreferencesWithCache _prefs;
  final AudioPlayer _player;
  final _changes = StreamController<bool>.broadcast();

  Future<void> preload() async {
    await _player.setPlayerMode(PlayerMode.lowLatency);
    await _player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.notificationRingtone,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
      ),
    );
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.setSource(AssetSource(_asset));
  }

  @override
  bool get soundOn => _prefs.getBool(_soundOnKey) ?? true;

  @override
  Stream<bool> watchSoundOn() => watchValue(() => soundOn, _changes.stream);

  @override
  Future<void> setSoundOn({required bool on}) async {
    await _prefs.setBool(_soundOnKey, on);
    _changes.add(on);
  }

  @override
  Future<void> play() async {
    await _player.stop();
    await _player.resume();
  }
}
