import 'dart:ui';

import 'package:book_shelved/core/design_system/glass/auto_glass_quality.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:flutter_test/flutter_test.dart';

const _budget = Duration(milliseconds: 16);
const _fast = Duration(milliseconds: 8);
const _slow = Duration(milliseconds: 24);

FrameTiming _frame(Duration raster) => FrameTiming(
  vsyncStart: 0,
  buildStart: 0,
  buildFinish: 1000,
  rasterStart: 1000,
  rasterFinish: 1000 + raster.inMicroseconds,
  rasterFinishWallTime: 1000 + raster.inMicroseconds,
);

void main() {
  group('FrameBudget', () {
    test('a slow frame takes one and a half refresh intervals', () {
      expect(
        FrameBudget.forRefreshRate(60).budget,
        const Duration(milliseconds: 25),
      );
      expect(
        FrameBudget.forRefreshRate(120).budget,
        const Duration(microseconds: 12500),
      );
      expect(
        FrameBudget.forRefreshRate(0).budget,
        const Duration(milliseconds: 25),
      );
    });

    test('a few slow frames are tolerated', () {
      final budget = FrameBudget(budget: _budget, window: 10, slowAllowed: 3);

      final overruns = [
        for (var i = 0; i < 3; i++) budget.overrun(_slow),
        for (var i = 0; i < 20; i++) budget.overrun(_fast),
      ];

      expect(overruns, everyElement(isFalse));
    });

    test('overruns when slow frames pass the share in the window', () {
      final budget = FrameBudget(budget: _budget, window: 10, slowAllowed: 3);

      for (var i = 0; i < 3; i++) {
        expect(budget.overrun(_slow), isFalse);
      }
      expect(budget.overrun(_slow), isTrue);
    });

    test('slow frames that leave the window stop counting', () {
      final budget = FrameBudget(budget: _budget, window: 10, slowAllowed: 3);

      for (var i = 0; i < 3; i++) {
        budget.overrun(_slow);
      }
      for (var i = 0; i < 10; i++) {
        budget.overrun(_fast);
      }

      for (var i = 0; i < 3; i++) {
        expect(budget.overrun(_slow), isFalse);
      }
    });

    test('a frame exactly on budget is not slow', () {
      final budget = FrameBudget(budget: _budget, window: 2, slowAllowed: 0);

      expect(budget.overrun(_budget), isFalse);
    });
  });

  group('AutoGlassQuality', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    AutoGlassQuality auto() {
      final quality = AutoGlassQuality(
        FrameBudget(budget: _budget, window: 10, slowAllowed: 3),
      );
      addTearDown(quality.dispose);
      return quality..watch();
    }

    test('starts with blur', () {
      expect(auto().value, GlassQuality.blur);
    });

    test('stays blurred while frames fit the budget', () {
      final quality = auto()
        ..report([for (var i = 0; i < 50; i++) _frame(_fast)]);

      expect(quality.value, GlassQuality.blur);
    });

    test('drops to solid when raster time stays over budget', () {
      final quality = auto()
        ..report([for (var i = 0; i < 4; i++) _frame(_slow)]);

      expect(quality.value, GlassQuality.solid);
    });

    test('stays solid once it has dropped', () {
      final quality = auto()
        ..report([for (var i = 0; i < 4; i++) _frame(_slow)])
        ..report([for (var i = 0; i < 50; i++) _frame(_fast)]);

      expect(quality.value, GlassQuality.solid);
    });

    test('slow builds alone do not drop the blur', () {
      final slowBuild = FrameTiming(
        vsyncStart: 0,
        buildStart: 0,
        buildFinish: _slow.inMicroseconds,
        rasterStart: _slow.inMicroseconds,
        rasterFinish: _slow.inMicroseconds + _fast.inMicroseconds,
        rasterFinishWallTime: _slow.inMicroseconds + _fast.inMicroseconds,
      );

      final quality = auto()..report(List.filled(20, slowBuild));

      expect(quality.value, GlassQuality.blur);
    });
  });
}
