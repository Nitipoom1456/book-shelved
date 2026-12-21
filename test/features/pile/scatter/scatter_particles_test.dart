import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_particles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an old book raises more dust than a new one', () {
    final fresh = ScatterParticles()
      ..puff('a', Offset.zero, age: 0, strength: 1);
    final old = ScatterParticles()..puff('a', Offset.zero, age: 1, strength: 1);

    expect(old.dustCount, AppMotion.smashDustPerLanding);
    expect(fresh.dustCount, lessThan(old.dustCount));
  });

  test('never holds more dust or pages than the caps', () {
    final particles = ScatterParticles();
    for (var i = 0; i < 40; i++) {
      particles
        ..puff('b$i', Offset.zero, age: 1, strength: 1)
        ..flutter('b$i', Offset.zero);
    }

    expect(particles.dustCount, AppMotion.smashDustMax);
    expect(particles.pageCount, AppMotion.smashPagesMax);
  });

  test('dust settles and pages drift down, then both are gone', () {
    final particles = ScatterParticles()
      ..puff('a', Offset.zero, age: 1, strength: 1)
      ..flutter('a', Offset.zero)
      ..advance(AppMotion.smashDustLife);
    expect(particles.dustCount, 0);
    expect(particles.pageCount, 1);

    particles.advance(AppMotion.smashPageLife);
    expect(particles.isEmpty, isTrue);
  });

  test('a new smash starts with no particles and a full set of pages', () {
    final particles = ScatterParticles();
    for (var i = 0; i < AppMotion.smashPagesMax; i++) {
      particles.flutter('b$i', Offset.zero);
    }

    particles
      ..reset()
      ..flutter('x', Offset.zero);

    expect(particles.dustCount, 0);
    expect(particles.pageCount, 1);
  });
}
