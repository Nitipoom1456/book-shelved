abstract base class Gong {
  bool get soundOn;

  Stream<bool> watchSoundOn();

  Future<void> setSoundOn({required bool on});

  Future<void> play();

  Future<void> playThud({required double loudness});

  Future<void> ring() => soundOn ? play() : Future.value();

  Future<void> thud({required double loudness}) =>
      soundOn ? playThud(loudness: loudness) : Future.value();
}
