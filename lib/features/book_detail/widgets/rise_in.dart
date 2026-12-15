import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:material_ui/material_ui.dart';

class RiseIn extends StatefulWidget {
  const new({
    required this.enabled,
    required this.delay,
    required this.child,
    super.key,
  });

  final bool enabled;
  final Duration delay;
  final Widget child;

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, value: 1);
  late bool _reduced;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = AppMotion.reduceMotion(context);
    if (!_started && widget.enabled) _start();
  }

  @override
  void didUpdateWidget(RiseIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_started && widget.enabled && !oldWidget.enabled) _start();
  }

  void _start() {
    _started = true;
    _controller
      ..duration = _reduced
          ? AppMotion.gongReduced
          : widget.delay + AppMotion.gongRise
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration = _controller.duration;
    final start = _reduced || duration == null
        ? 0.0
        : widget.delay.inMicroseconds / duration.inMicroseconds;
    final curve = Interval(
      start,
      1,
      curve: _reduced ? AppMotion.standardCurve : AppMotion.enterCurve,
    );
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final value = curve.transform(_controller.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(
              0,
              _reduced ? 0 : AppMotion.gongRiseOffset * (1 - value),
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
