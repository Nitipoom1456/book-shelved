import 'dart:async';

import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/motion/shake.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class SensorShake extends Shake {
  new(this._prefs);

  static const _smashOnKey = 'shake_smashes_pile';

  static Future<SensorShake> load() async => SensorShake(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_smashOnKey},
      ),
    ),
  );

  final SharedPreferencesWithCache _prefs;
  final _changes = StreamController<bool>.broadcast();

  @override
  bool get smashOn => _prefs.getBool(_smashOnKey) ?? true;

  @override
  Stream<bool> watchSmashOn() => watchValue(() => smashOn, _changes.stream);

  @override
  Future<void> setSmashOn({required bool on}) async {
    await _prefs.setBool(_smashOnKey, on);
    _changes.add(on);
  }

  @override
  Stream<ShakeSample> samples() =>
      userAccelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).map(
        (event) => (
          x: event.x,
          y: event.y,
          z: event.z,
          at: Duration(microseconds: event.timestamp.microsecondsSinceEpoch),
        ),
      );
}
