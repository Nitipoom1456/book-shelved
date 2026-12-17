import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/themes/app_background.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class ThemeBackdrop extends StatefulWidget {
  const new({super.key, this.painter, this.still = false, this.safeTop = 0});

  final BackgroundPainter? painter;
  final bool still;
  final double safeTop;

  @override
  State<ThemeBackdrop> createState() => _ThemeBackdropState();
}

class _ThemeBackdropState extends State<ThemeBackdrop>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final AppLifecycleListener _lifecycle;
  final _seconds = ValueNotifier<double>(0);
  Duration _banked = Duration.zero;
  Duration _elapsed = Duration.zero;
  BackgroundPainter? _prepared;
  bool _calm = true;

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
  void didUpdateWidget(ThemeBackdrop oldWidget) {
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
      if (mounted) setState(() {});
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
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _BackdropPainter(
        _painter,
        AppColors.of(context),
        _seconds,
        widget.safeTop,
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class _BackdropPainter extends CustomPainter {
  new(this.background, this.colors, this.seconds, this.safeTop)
    : super(repaint: seconds);

  final BackgroundPainter background;
  final AppColors colors;
  final ValueListenable<double> seconds;
  final double safeTop;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    background.paint(canvas, size, colors, seconds.value, safeTop: safeTop);
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.colors != colors ||
      oldDelegate.safeTop != safeTop;
}
