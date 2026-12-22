typedef ShakeSample = ({double x, double y, double z, Duration at});

abstract base class Shake {
  bool get smashOn;

  Stream<bool> watchSmashOn();

  Future<void> setSmashOn({required bool on});

  Stream<ShakeSample> samples();
}
