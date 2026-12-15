import 'dart:collection';

import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

class FrameBudget {
  new({required this.budget, this.window = 120, this.slowAllowed = 30});

  factory forRefreshRate(double hertz) => FrameBudget(
    budget: Duration(
      microseconds:
          (1.5 * Duration.microsecondsPerSecond / (hertz > 0 ? hertz : 60))
              .round(),
    ),
  );

  final Duration budget;
  final int window;
  final int slowAllowed;

  final _recent = ListQueue<bool>();
  int _slow = 0;

  bool overrun(Duration raster) {
    final slow = raster > budget;
    _recent.addLast(slow);
    if (slow) _slow++;
    if (_recent.length > window && _recent.removeFirst()) _slow--;
    return _slow > slowAllowed;
  }
}

class AutoGlassQuality extends ValueNotifier<GlassQuality> {
  new(this._budget) : super(GlassQuality.blur);

  final FrameBudget _budget;

  bool _watching = false;

  void watch() {
    if (_watching || value == GlassQuality.solid) return;
    _watching = true;
    SchedulerBinding.instance.addTimingsCallback(report);
  }

  void _stop() {
    if (!_watching) return;
    _watching = false;
    SchedulerBinding.instance.removeTimingsCallback(report);
  }

  void report(List<FrameTiming> timings) {
    if (value == GlassQuality.solid) return;
    if (!timings.any((timing) => _budget.overrun(timing.rasterDuration))) {
      return;
    }
    value = GlassQuality.solid;
    _stop();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
