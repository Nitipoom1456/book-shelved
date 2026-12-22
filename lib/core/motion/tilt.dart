typedef TiltSample = ({double rate, Duration at});

abstract base class Tilt {
  bool get tiltOn;

  Stream<bool> watchTiltOn();

  Future<void> setTiltOn({required bool on});

  Stream<TiltSample> samples();
}
