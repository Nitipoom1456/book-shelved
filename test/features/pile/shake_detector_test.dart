import 'dart:math' as math;

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/motion/shake.dart';
import 'package:book_shelved/features/pile/pile_shake.dart';
import 'package:flutter_test/flutter_test.dart';

const _step = Duration(milliseconds: 20);

typedef _Axes = ({double x, double y, double z});

typedef _Seen = ({Duration at, ShakeEvent shake});

Iterable<ShakeSample> _trace(
  Duration length,
  _Axes Function(double seconds) at, {
  Duration from = Duration.zero,
}) sync* {
  for (var t = Duration.zero; t < length; t += _step) {
    final axes = at(t.inMicroseconds / Duration.microsecondsPerSecond);
    yield (x: axes.x, y: axes.y, z: axes.z, at: from + t);
  }
}

List<_Seen> _run(Iterable<ShakeSample> samples, {ShakeDetector? detector}) {
  final shakes = detector ?? ShakeDetector();
  return [
    for (final sample in samples)
      if (shakes.add(sample) case final shake?) (at: sample.at, shake: shake),
  ];
}

_Axes _side(double amplitude, double hertz, double seconds) =>
    (x: amplitude * math.sin(2 * math.pi * hertz * seconds), y: 0, z: 0);

Iterable<_Seen> _hard(List<_Seen> seen) => seen.where((s) => s.shake.hard);

Iterable<_Seen> _light(List<_Seen> seen) => seen.where((s) => !s.shake.hard);

void main() {
  final noise = math.Random(30);
  double jitter(double size) => (noise.nextDouble() * 2 - 1) * size;

  test('walking with the phone in hand never shakes the pile', () {
    final seen = _run(
      _trace(
        const Duration(seconds: 20),
        (s) => (
          x: 1.2 * math.sin(2 * math.pi * 1 * s) + jitter(0.4),
          y: 0.8 * math.sin(2 * math.pi * 2 * s + 1) + jitter(0.4),
          z: 3.5 * math.sin(2 * math.pi * 2 * s) + jitter(0.6),
        ),
      ),
    );

    expect(seen, isEmpty);
  });

  test('a bumpy car ride never smashes the pile', () {
    final bumps = {for (var i = 1; i < 30; i += 3) i};
    final seen = _run(
      _trace(const Duration(seconds: 30), (s) {
        final bump = bumps.contains(s.floor()) && s - s.floor() < 0.06;
        final pothole =
            s >= 15.0 && s < 15.3 && (s * 10).floor().isEven && s % 0.1 < 0.04;
        return (
          x: jitter(0.8),
          y: 1.5 * math.sin(2 * math.pi * 15 * s) + jitter(0.5),
          z: bump || pothole ? 18 + jitter(1) : jitter(1),
        );
      }),
    );

    expect(_hard(seen), isEmpty);
  });

  test('jogging heel strikes do not smash the pile', () {
    const cadence = 2.8;
    final seen = _run(
      _trace(const Duration(seconds: 20), (s) {
        final phase = (s * cadence) % 1;
        return (x: jitter(1), y: jitter(1), z: phase < 0.08 ? 25 : jitter(2));
      }),
    );

    expect(_hard(seen), isEmpty);
  });

  test('a light shake wobbles without smashing', () {
    final seen = _run(
      _trace(const Duration(seconds: 1), (s) => _side(10, 3, s)),
    );

    expect(_light(seen), isNotEmpty);
    expect(_hard(seen), isEmpty);
    expect(
      seen.map((s) => s.shake.strength),
      everyElement(closeTo(10 / AppMotion.shakeHardAcceleration, 0.05)),
    );
  });

  test('a harder light shake wobbles harder', () {
    double strengthOf(double amplitude) =>
        _run(_trace(const Duration(seconds: 1), (s) => _side(amplitude, 3, s)))
            .first
            .shake
            .strength;

    expect(strengthOf(16), greaterThan(strengthOf(10)));
  });

  test('light wobbles are spaced out while the shake goes on', () {
    final seen = _run(
      _trace(const Duration(seconds: 3), (s) => _side(12, 4, s)),
    );

    for (var i = 1; i < seen.length; i++) {
      expect(
        seen[i].at - seen[i - 1].at,
        greaterThanOrEqualTo(AppMotion.shakeLightGap),
      );
    }
  });

  test('a hard shake smashes once, at full strength', () {
    final seen = _run(
      _trace(const Duration(seconds: 1), (s) => _side(25, 4, s)),
    );

    expect(_hard(seen), hasLength(1));
    expect(_hard(seen).single.shake.strength, 1);
  });

  test('a hard shake that goes on smashes again only after the cooldown', () {
    final seen = _hard(
      _run(_trace(const Duration(seconds: 5), (s) => _side(25, 4, s))),
    ).toList();

    expect(seen, hasLength(greaterThan(1)));
    for (var i = 1; i < seen.length; i++) {
      expect(
        seen[i].at - seen[i - 1].at,
        greaterThanOrEqualTo(AppMotion.shakeCooldown),
      );
    }
  });

  test('nothing wobbles during the cooldown after a smash', () {
    final shakes = ShakeDetector();
    final hard = _run(
      _trace(const Duration(milliseconds: 600), (s) => _side(25, 4, s)),
      detector: shakes,
    );
    final smashedAt = _hard(hard).single.at;
    final after = _run(
      _trace(
        const Duration(seconds: 1),
        (s) => _side(12, 4, s),
        from: const Duration(milliseconds: 600),
      ),
      detector: shakes,
    );

    expect(after, isEmpty);
    expect(
      const Duration(milliseconds: 1600) - smashedAt,
      lessThan(AppMotion.shakeCooldown),
    );
  });

  test('two hard jolts alone are not a hard shake', () {
    final seen = _run(
      _trace(
        const Duration(seconds: 1),
        (s) =>
            (x: s < 0.3 ? 25 * math.sin(2 * math.pi * 4 * s) : 0, y: 0, z: 0),
      ),
    );

    expect(_hard(seen), isEmpty);
    expect(_light(seen), isNotEmpty);
  });

  test('reset forgets an earlier cooldown', () {
    final shakes = ShakeDetector();
    _run(
      _trace(const Duration(milliseconds: 600), (s) => _side(25, 4, s)),
      detector: shakes,
    );
    shakes.reset();

    final again = _run(
      _trace(
        const Duration(milliseconds: 600),
        (s) => _side(25, 4, s),
        from: const Duration(milliseconds: 600),
      ),
      detector: shakes,
    );

    expect(_hard(again), hasLength(1));
  });
}
