import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/themes/app_background.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

final class ThemeTime {
  const new({required this.seconds, required this.calm, required this.ready});

  final ValueListenable<double> seconds;
  final bool calm;
  final int ready;
}

class ThemeClock extends StatefulWidget {
  const new({required this.child, super.key, this.painter, this.still = false});

  final Widget child;
  final BackgroundPainter? painter;
  final bool still;

  static ThemeTime? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ThemeTimeScope>()?.time;

  @override
  State<ThemeClock> createState() => _ThemeClockState();
}

class _ThemeClockState extends State<ThemeClock>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final AppLifecycleListener _lifecycle;
  final _seconds = ValueNotifier<double>(0);
  Duration _banked = Duration.zero;
  Duration _elapsed = Duration.zero;
  BackgroundPainter? _prepared;
  bool _calm = true;
  int _ready = 0;

  BackgroundPainter get _painter => widget.painter ?? AppBackground.of(context);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _sync());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refresh();
  }

  @override
  void didUpdateWidget(ThemeClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refresh();
  }

  void _refresh() {
    _calm =
        widget.still ||
        !(ModalRoute.of(context)?.isCurrent ?? true) ||
        MediaQuery.disableAnimationsOf(context) ||
        GlassQualityScope.of(context) != GlassQuality.blur;
    _prepare();
    _sync();
  }

  void _prepare() {
    final painter = _painter;
    if (identical(painter, _prepared)) return;
    _prepared = painter;
    painter.prepare().then((_) {
      if (mounted) setState(() => _ready++);
    }).ignore();
  }

  bool get _resumed => switch (SchedulerBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed => true,
    _ => false,
  };

  void _sync() {
    final move = (_prepared?.moves ?? false) && !_calm && _resumed;
    if (move && !_ticker.isActive) {
      _ticker.start();
    } else if (!move && _ticker.isActive) {
      _banked += _elapsed;
      _elapsed = Duration.zero;
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    _elapsed = elapsed;
    _seconds.value =
        (_banked + elapsed).inMicroseconds / Duration.microsecondsPerSecond;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ThemeTimeScope(
    time: ThemeTime(seconds: _seconds, calm: _calm, ready: _ready),
    child: widget.child,
  );
}

class _ThemeTimeScope extends InheritedWidget {
  const new({required this.time, required super.child});

  final ThemeTime time;

  @override
  bool updateShouldNotify(_ThemeTimeScope oldWidget) =>
      oldWidget.time.calm != time.calm ||
      oldWidget.time.ready != time.ready ||
      oldWidget.time.seconds != time.seconds;
}
