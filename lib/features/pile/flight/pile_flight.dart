import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

typedef PoseReport = Map<String, ScatterPose> Function();

class PileFlight extends ChangeNotifier {
  new({required TickerProvider vsync}) {
    _ticker = vsync.createTicker(_tick);
  }

  static const _sideSalt = 0xa4c5;

  late final Ticker _ticker;
  final hidden = ValueNotifier<Set<String>>(const {});
  final _flights = <String, _Flight>{};
  PoseReport? report;
  Size _area = Size.zero;
  double _reach = 0;

  Iterable<String> get ids => _flights.keys;

  bool get isFlying => _ticker.isActive;

  ScatterPose poseOf(String id) => _flights[id]!.pose;

  void detach(PoseReport leaving) {
    if (report == leaving) report = null;
  }

  void measure(Size area, {required double reach}) {
    _area = area;
    _reach = reach;
  }

  void run(VoidCallback change) {
    final from = {
      ...?report?.call(),
      for (final MapEntry(key: id, value: flight) in _flights.entries)
        id: flight.pose,
    };
    _stop();
    for (final MapEntry(key: id, value: pose) in from.entries) {
      if (_onScreen(pose)) _flights[id] = _Flight.parked(pose);
    }
    hidden.value = from.keys.toSet();
    notifyListeners();
    change();
    WidgetsBinding.instance.addPostFrameCallback((_) => _launch(from));
  }

  void _launch(Map<String, ScatterPose> from) {
    final to = report?.call() ?? const {};
    _flights.clear();
    final moving = [
      for (final MapEntry(key: id, value: start) in from.entries)
        if (to[id] case final end?
            when (_onScreen(start) || _onScreen(end)) && _moved(start, end))
          (id: id, start: start, end: end),
    ]..sort((a, b) => b.end.center.dy.compareTo(a.end.center.dy));
    final stagger = moving.isEmpty
        ? Duration.zero
        : _shorter(
            AppMotion.arrangeStagger,
            AppMotion.arrangeMaxStagger ~/ moving.length,
          );
    for (final (rank, move) in moving.indexed) {
      _flights[move.id] = _Flight(
        start: move.start,
        end: move.end,
        delay: stagger * rank,
        side: StableSeed.unit(move.id, salt: _sideSalt) < 0.5 ? -1 : 1,
      );
    }
    hidden.value = _flights.keys.toSet();
    notifyListeners();
    if (_flights.isEmpty) return;
    _ticker.start().ignore();
  }

  void _tick(Duration elapsed) {
    var done = true;
    for (final flight in _flights.values) {
      flight.advance(elapsed);
      done &= flight.landed;
    }
    if (done) {
      _stop();
      hidden.value = const {};
    }
    notifyListeners();
  }

  void _stop() {
    _ticker.stop();
    _flights.clear();
  }

  bool _onScreen(ScatterPose pose) =>
      (Offset.zero & _area).inflate(_reach).contains(pose.center);

  static bool _moved(ScatterPose start, ScatterPose end) =>
      (start.center - end.center).distance > AppMotion.arrangeStillDistance ||
      (start.angle - end.angle).abs() > AppMotion.arrangeStillAngle;

  static Duration _shorter(Duration a, Duration b) => a < b ? a : b;

  @override
  void dispose() {
    _ticker.dispose();
    hidden.dispose();
    super.dispose();
  }
}

class _Flight {
  new({
    required this.start,
    required this.end,
    required this.delay,
    required this.side,
  }) : _spring = SpringSimulation(AppMotion.springSoft, 0, 1, 0),
       pose = start;

  new parked(ScatterPose at)
    : start = at,
      end = at,
      delay = Duration.zero,
      side = 0,
      _spring = SpringSimulation(AppMotion.springSoft, 1, 1, 0),
      pose = at;

  final ScatterPose start;
  final ScatterPose end;
  final Duration delay;
  final double side;
  final SpringSimulation _spring;
  ScatterPose pose;
  bool landed = false;

  void advance(Duration elapsed) {
    final seconds =
        math.max(0, (elapsed - delay).inMicroseconds) /
        Duration.microsecondsPerSecond;
    landed = _spring.isDone(seconds);
    final progress = landed ? 1.0 : _spring.x(seconds);
    final travel = end.center - start.center;
    final arc =
        side *
        AppMotion.arrangeArc *
        math.min(1, travel.dy.abs() / AppMotion.arrangeArcReach) *
        math.sin(math.pi * progress.clamp(0.0, 1.0));
    pose = (
      center: start.center + travel * progress + Offset(arc, 0),
      angle: start.angle + _turn(start.angle, end.angle) * progress,
    );
  }

  static double _turn(double from, double to) {
    final turn = (to - from) % (2 * math.pi);
    return turn > math.pi ? turn - 2 * math.pi : turn;
  }
}

class PileFlightScope extends InheritedWidget {
  const new({required this.flight, required super.child, super.key});

  final PileFlight flight;

  static PileFlight? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PileFlightScope>()?.flight;

  @override
  bool updateShouldNotify(PileFlightScope oldWidget) =>
      flight != oldWidget.flight;
}

class FlightHidden extends StatelessWidget {
  const new({required this.bookId, required this.child, super.key});

  final String bookId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final flight = PileFlightScope.maybeOf(context);
    if (flight == null) return child;
    return ValueListenableBuilder(
      valueListenable: flight.hidden,
      builder: (context, hidden, child) =>
          Opacity(opacity: hidden.contains(bookId) ? 0 : 1, child: child),
      child: child,
    );
  }
}
