import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/splash/splash_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

Duration _ms(int ms) => Duration(milliseconds: ms);

void main() {
  const grow = SplashTimeline.grow(books: 4);
  const fade = SplashTimeline.fade();

  group('grow', () {
    test('plays in 900 ms', () {
      expect(grow.length, _ms(900));
      expect(grow.isDone(_ms(899)), isFalse);
      expect(grow.isDone(_ms(900)), isTrue);
    });

    test('the logo books grow over 400 ms', () {
      expect(grow.grow(Duration.zero), 0);
      expect(grow.grow(_ms(200)), inExclusiveRange(0, 1));
      expect(grow.grow(_ms(400)), 1);
    });

    test('the books take their colour from 120 ms to 280 ms', () {
      expect(grow.tint(_ms(120)), 0);
      expect(grow.tint(_ms(200)), closeTo(0.5, 0.001));
      expect(grow.tint(_ms(280)), 1);
    });

    test('the background turns to the canvas over 400 ms', () {
      expect(grow.background(Duration.zero), 0);
      expect(grow.background(_ms(400)), 1);
    });

    test('the chrome fades in from 450 ms to 700 ms', () {
      expect(grow.chrome(_ms(450)), 0);
      expect(grow.chrome(_ms(575)), inExclusiveRange(0, 1));
      expect(grow.chrome(_ms(700)), 1);
    });

    test('the top rows stay hidden until the logo books hand off', () {
      expect(grow.row(0, _ms(399)).opacity, 0);
      expect(grow.row(3, _ms(400)).opacity, 1);
    });

    test('the rest of the pile rises 160 px, 16 ms apart, top first', () {
      expect(grow.riseStart(4), _ms(120));
      expect(grow.riseStart(5), _ms(136));
      expect(grow.riseStart(40), _ms(216));
      expect(grow.row(4, _ms(119)), (dy: AppMotion.splashRise, opacity: 0));
      final rising = grow.row(4, _ms(180));
      expect(rising.dy, inExclusiveRange(0, AppMotion.splashRise));
      expect(rising.opacity, inExclusiveRange(0, 1));
    });

    test('the pile lands with a 4 px dip that settles by the end', () {
      expect(grow.landingDip(_ms(399)), 0);
      var deepest = 0.0;
      for (var ms = 400; ms <= 900; ms++) {
        final dip = grow.landingDip(_ms(ms));
        if (dip > deepest) deepest = dip;
      }
      expect(deepest, closeTo(AppMotion.splashLandBounce, 0.05));
      expect(grow.landingDip(_ms(900)).abs(), lessThan(0.5));
      expect(grow.row(20, _ms(900)).dy.abs(), lessThan(0.5));
    });

    test('logo books without a spine fade out', () {
      const two = SplashTimeline.grow(books: 2);
      expect(two.logoOpacity(1, _ms(150)), 1);
      expect(two.logoOpacity(2, Duration.zero), 1);
      expect(two.logoOpacity(2, _ms(150)), 0);
    });
  });

  group('fade', () {
    test('cross-fades the cover away in 250 ms and leaves the page alone', () {
      expect(fade.length, AppMotion.splashReduced);
      expect(fade.cover(Duration.zero), 1);
      expect(fade.cover(_ms(250)), 0);
      expect(fade.chrome(Duration.zero), 1);
      expect(fade.background(Duration.zero), 1);
      expect(fade.row(0, Duration.zero), SplashTimeline.still);
    });
  });
}
