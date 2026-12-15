abstract base class Gong {
  bool get soundOn;

  Stream<bool> watchSoundOn();

  Future<void> setSoundOn({required bool on});

  Future<void> play();

  Future<void> ring() => soundOn ? play() : Future.value();
}
