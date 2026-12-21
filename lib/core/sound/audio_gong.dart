import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AudioGong extends Gong {
  new(this._prefs, this._player, this._thud);

  static const _soundOnKey = 'gong_sound_on';
  static const _asset = 'audio/gong.m4a';
  static const _thudAsset = 'audio/thud.m4a';

  static Future<AudioGong> load() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_soundOnKey},
      ),
    );
    return AudioGong(
      prefs,
      AudioPlayer(playerId: 'gong'),
      AudioPlayer(playerId: 'thud'),
    )..preload().ignore();
  }

  final SharedPreferencesWithCache _prefs;
  final AudioPlayer _player;
  final AudioPlayer _thud;
  final _changes = StreamController<bool>.broadcast();

  Future<void> preload() async {
    await Future.wait([_prepare(_player, _asset), _prepare(_thud, _thudAsset)]);
  }

  Future<void> _prepare(AudioPlayer player, String asset) async {
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.notificationRingtone,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
      ),
    );
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource(asset));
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

  @override
  Future<void> playThud({required double loudness}) async {
    await _thud.stop();
    await _thud.setVolume(loudness.clamp(0, 1));
    await _thud.resume();
  }
}
