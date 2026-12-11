import 'dart:async';

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SplashStage { holding, leaving, done }

class SplashCubit extends Cubit<SplashStage> {
  new({
    Duration holdMin = AppMotion.splashHoldMin,
    Duration holdMax = AppMotion.splashHoldMax,
  }) : super(SplashStage.holding) {
    _min = Timer(holdMin, _minPassed);
    _max = Timer(holdMax, _leave);
  }

  late final Timer _min;
  late final Timer _max;
  bool _ready = false;
  bool _minDone = false;

  void ready() {
    _ready = true;
    if (_minDone) _leave();
  }

  void left() {
    if (state == SplashStage.done) return;
    _stopTimers();
    emit(SplashStage.done);
  }

  void _minPassed() {
    _minDone = true;
    if (_ready) _leave();
  }

  void _leave() {
    if (state != SplashStage.holding) return;
    _stopTimers();
    emit(SplashStage.leaving);
  }

  void _stopTimers() {
    _min.cancel();
    _max.cancel();
  }

  @override
  Future<void> close() {
    _stopTimers();
    return super.close();
  }
}
