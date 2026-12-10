import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:material_ui/material_ui.dart';

class StaggeredEntrance extends StatefulWidget {
  const new({required this.children, this.spacing = 0, super.key});

  final List<Widget> children;
  final double spacing;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  ModalRoute<Object?>? _route;
  Animation<double>? _routeAnimation;

  Duration get _total =>
      AppMotion.heroContentFade +
      AppMotion.heroContentStagger * (widget.children.length - 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = _total;
    _route = ModalRoute.of(context);
    final animation = _route?.animation;
    if (!identical(animation, _routeAnimation)) {
      _routeAnimation?.removeStatusListener(_routeChanged);
      _routeAnimation = animation?..addStatusListener(_routeChanged);
    }
    if (AppMotion.reduceMotion(context)) {
      _controller.value = 1;
    } else if (_landed) {
      _controller.forward();
    }
  }

  bool get _landed {
    final route = _route;
    if (route == null) return true;
    return !route.offstage && (route.animation?.isCompleted ?? true);
  }

  void _routeChanged(AnimationStatus status) {
    if (_landed) _controller.forward();
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_routeChanged);
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _itemAnimation(int index) {
    final total = _total.inMicroseconds;
    final start = (AppMotion.heroContentStagger * index).inMicroseconds;
    final end = start + AppMotion.heroContentFade.inMicroseconds;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start / total, end / total, curve: AppMotion.enterCurve),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: widget.spacing,
      children: [
        for (final (index, child) in widget.children.indexed)
          _Rise(animation: _itemAnimation(index), child: child),
      ],
    );
  }
}

class _Rise extends AnimatedWidget {
  const new({required Animation<double> animation, required this.child})
    : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final value = (listenable as Animation<double>).value;
    return Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, AppMotion.heroContentRise * (1 - value)),
        child: child,
      ),
    );
  }
}
