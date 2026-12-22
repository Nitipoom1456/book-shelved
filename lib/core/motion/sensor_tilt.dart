import 'dart:async';

import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/motion/tilt.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class SensorTilt extends Tilt {
  new(this._prefs);

  static const _tiltOnKey = 'tilt_turns_pile';

  static Future<SensorTilt> load() async => SensorTilt(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_tiltOnKey},
      ),
    ),
  );

  final SharedPreferencesWithCache _prefs;
  final _changes = StreamController<bool>.broadcast();

  @override
  bool get tiltOn => _prefs.getBool(_tiltOnKey) ?? true;

  @override
  Stream<bool> watchTiltOn() => watchValue(() => tiltOn, _changes.stream);

  @override
  Future<void> setTiltOn({required bool on}) async {
    await _prefs.setBool(_tiltOnKey, on);
    _changes.add(on);
  }

  @override
  Stream<TiltSample> samples() =>
      gyroscopeEventStream(samplingPeriod: SensorInterval.gameInterval).map(
        (event) => (
          rate: event.y,
          at: Duration(microseconds: event.timestamp.microsecondsSinceEpoch),
        ),
      );
}
