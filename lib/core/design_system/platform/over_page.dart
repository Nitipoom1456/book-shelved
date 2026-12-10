import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:material_ui/material_ui.dart';

class OverPage<T> extends Page<T> {
  const new({required this.child, super.key, super.name});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _OverPageRoute<T>(
    page: this,
    reduceMotion: AppMotion.reduceMotion(context),
  );
}

class _OverPageRoute<T> extends PageRoute<T> {
  new({required OverPage<T> page, required this.reduceMotion})
    : super(settings: page);

  final bool reduceMotion;

  OverPage<T> get _page => settings as OverPage<T>;

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      reduceMotion ? AppMotion.heroReduced : AppMotion.hero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final fade = FadeTransition(
      opacity: reduceMotion
          ? animation
          : CurvedAnimation(parent: animation, curve: _backgroundFade),
      child: child,
    );
    return switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => _EdgeSwipeBack(
        route: this,
        controller: controller!,
        child: fade,
      ),
      _ => fade,
    };
  }

  static final _backgroundFade = Interval(
    _fraction(AppMotion.heroBackgroundDelay),
    _fraction(AppMotion.heroBackgroundDelay + AppMotion.heroBackgroundFade),
    curve: AppMotion.standardCurve,
  );

  static double _fraction(Duration part) =>
      part.inMicroseconds / AppMotion.hero.inMicroseconds;
}

class _EdgeSwipeBack extends StatefulWidget {
  const new({
    required this.route,
    required this.controller,
    required this.child,
  });

  static const edgeWidth = 20.0;
  static const flingVelocity = 1.0;

  final PageRoute<Object?> route;
  final AnimationController controller;
  final Widget child;

  @override
  State<_EdgeSwipeBack> createState() => _EdgeSwipeBackState();
}

class _EdgeSwipeBackState extends State<_EdgeSwipeBack> {
  NavigatorState? _navigator;

  AnimationController get _controller => widget.controller;

  bool get _enabled =>
      widget.route.isCurrent &&
      !widget.route.isFirst &&
      widget.route.popDisposition != RoutePopDisposition.doNotPop &&
      !_controller.isAnimating;

  void _start(DragStartDetails details) {
    if (!_enabled) return;
    _navigator = widget.route.navigator?..didStartUserGesture();
  }

  void _update(DragUpdateDetails details) {
    if (_navigator == null) return;
    _controller.value -= details.primaryDelta! / context.size!.width;
  }

  void _end(DragEndDetails details) {
    final navigator = _navigator;
    if (navigator == null) return;
    _navigator = null;
    final velocity = details.velocity.pixelsPerSecond.dx / context.size!.width;
    final stay = velocity.abs() >= _EdgeSwipeBack.flingVelocity
        ? velocity <= 0
        : _controller.value > 0.5;
    if (stay) {
      _controller.forward();
    } else {
      navigator.pop();
    }
    if (_controller.isAnimating) {
      void stopped(AnimationStatus status) {
        if (status.isAnimating) return;
        navigator.didStopUserGesture();
        _controller.removeStatusListener(stopped);
      }

      _controller.addStatusListener(stopped);
    } else {
      navigator.didStopUserGesture();
    }
  }

  void _cancel() {
    final navigator = _navigator;
    if (navigator == null) return;
    _navigator = null;
    _controller.forward();
    navigator.didStopUserGesture();
  }

  @override
  Widget build(BuildContext context) {
    final edge = MediaQuery.paddingOf(context).left;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: edge > _EdgeSwipeBack.edgeWidth
              ? edge
              : _EdgeSwipeBack.edgeWidth,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: _start,
            onHorizontalDragUpdate: _update,
            onHorizontalDragEnd: _end,
            onHorizontalDragCancel: _cancel,
          ),
        ),
      ],
    );
  }
}
