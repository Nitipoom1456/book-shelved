import 'package:material_ui/material_ui.dart';

class PileFloorPhysics extends ScrollPhysics {
  const new({required this.floor, required this.onFloor, super.parent});

  final ValueGetter<double> floor;
  final ValueChanged<double> onFloor;

  @override
  PileFloorPhysics applyTo(ScrollPhysics? ancestor) => PileFloorPhysics(
    floor: floor,
    onFloor: onFloor,
    parent: buildParent(ancestor),
  );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final simulation = super.createBallisticSimulation(position, velocity);
    final floor = this.floor();
    if (simulation == null ||
        velocity <= 0 ||
        position.pixels >= floor - Tolerance.defaultTolerance.distance) {
      return simulation;
    }
    return _StopAt(simulation, floor, onFloor);
  }
}

class _StopAt extends Simulation {
  new(this._inner, this._floor, this._onFloor)
    : super(tolerance: _inner.tolerance);

  final Simulation _inner;
  final double _floor;
  final ValueChanged<double> _onFloor;
  bool _hit = false;

  @override
  double x(double time) {
    final x = _inner.x(time);
    return x < _floor ? x : _floor;
  }

  @override
  double dx(double time) => _inner.dx(time);

  @override
  bool isDone(double time) {
    if (_inner.x(time) < _floor) return _inner.isDone(time);
    if (!_hit) {
      _hit = true;
      _onFloor(_inner.dx(time));
    }
    return true;
  }
}
