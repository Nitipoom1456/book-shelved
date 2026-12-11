import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

const _justBefore = Duration(milliseconds: 1);

void main() {
  group('hold', () {
    test('starts holding', () {
      fakeAsync((async) {
        expect(SplashCubit().state, SplashStage.holding);
      });
    });

    test('holds for the minimum even when ready at once', () {
      fakeAsync((async) {
        final cubit = SplashCubit()..ready();
        async.elapse(AppMotion.splashHoldMin - _justBefore);
        expect(cubit.state, SplashStage.holding);
        async.elapse(_justBefore);
        expect(cubit.state, SplashStage.leaving);
      });
    });

    test('leaves as soon as it is ready after the minimum', () {
      fakeAsync((async) {
        final cubit = SplashCubit();
        async.elapse(AppMotion.splashHoldMin + AppMotion.quick);
        expect(cubit.state, SplashStage.holding);
        cubit.ready();
        expect(cubit.state, SplashStage.leaving);
      });
    });

    test('leaves at the maximum when it never gets ready', () {
      fakeAsync((async) {
        final cubit = SplashCubit();
        async.elapse(AppMotion.splashHoldMax - _justBefore);
        expect(cubit.state, SplashStage.holding);
        async.elapse(_justBefore);
        expect(cubit.state, SplashStage.leaving);
      });
    });

    test('leaves once', () {
      fakeAsync((async) {
        final stages = <SplashStage>[];
        final cubit = SplashCubit()..stream.listen(stages.add);
        async.elapse(AppMotion.splashHoldMin);
        cubit.ready();
        async.elapse(AppMotion.splashHoldMax);
        cubit.ready();
        async.flushMicrotasks();
        expect(stages, [SplashStage.leaving]);
      });
    });

    test('closing stops the timers', () {
      fakeAsync((async) {
        SplashCubit().close().ignore();
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);
      });
    });
  });

  blocTest<SplashCubit, SplashStage>(
    'ready, then the exit ends: leaving, then done',
    build: () => SplashCubit(holdMin: Duration.zero),
    act: (cubit) async {
      cubit.ready();
      await Future<void>.delayed(Duration.zero);
      cubit
        ..ready()
        ..left()
        ..left();
    },
    expect: () => [SplashStage.leaving, SplashStage.done],
  );

  blocTest<SplashCubit, SplashStage>(
    'the maximum hold ends it without ready',
    build: () => SplashCubit(holdMin: Duration.zero, holdMax: Duration.zero),
    wait: AppMotion.instant,
    expect: () => [SplashStage.leaving],
  );
}
