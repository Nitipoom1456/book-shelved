import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart';

class ScatterWorld {
  new({required this.area, required this.floor, Rect? heap, this._onImpact})
    : _world = World(Vector2(0, AppMotion.smashGravity / _scale)) {
    _world.setContactListener(_ImpactListener(this));
    _wall(
      Rect.fromLTRB(-area.width, floor, area.width * 2, floor + area.height),
    );
    _wall(Rect.fromLTRB(-area.width, -area.height * 2, 0, floor));
    _wall(Rect.fromLTRB(area.width, -area.height * 2, area.width * 2, floor));
    if (heap != null && !heap.isEmpty) _wall(heap);
  }

  static const double _scale = AppMotion.smashPixelsPerMeter;

  final Size area;
  final double floor;
  final World _world;
  final _bodies = <String, Body>{};
  final VoidCallback? _onImpact;
  bool _armed = false;
  Duration _pending = Duration.zero;
  Duration _moving = Duration.zero;

  Iterable<String> get ids => _bodies.keys;

  int get length => _bodies.length;

  bool contains(String id) => _bodies.containsKey(id);

  bool get isSettled => _bodies.values.every((body) => !body.isAwake);

  void add(
    String id,
    Size size,
    ScatterPose pose, {
    Offset velocity = Offset.zero,
    double spin = 0,
    int layer = 0,
    bool awake = true,
  }) {
    remove(id);
    final body =
        _world.createBody(
          BodyDef(
            type: BodyType.dynamic,
            position: _meters(pose.center),
            angle: pose.angle,
            linearVelocity: _meters(velocity),
            angularVelocity: spin,
            linearDamping: AppMotion.smashLinearDamping,
            angularDamping: AppMotion.smashAngularDamping,
            isAwake: awake,
          ),
        )..createFixture(
          FixtureDef(
            PolygonShape()
              ..setAsBoxXY(size.width / 2 / _scale, size.height / 2 / _scale),
            density: 1,
            friction: AppMotion.smashFriction,
            restitution: AppMotion.smashRestitution,
            filter: Filter()
              ..categoryBits = _layerBit(layer)
              ..maskBits = _layerBit(layer) | _wallBit,
          ),
        );
    _bodies[id] = body;
    if (awake) _moving = Duration.zero;
  }

  void remove(String id) {
    final body = _bodies.remove(id);
    if (body != null) _world.destroyBody(body);
  }

  ScatterPose poseOf(String id) {
    final body = _bodies[id]!;
    return (center: _pixels(body.position), angle: body.angle);
  }

  void arm() => _armed = true;

  void nudge(double velocity) {
    final change = velocity.clamp(
      -AppMotion.smashNudgeMax,
      AppMotion.smashNudgeMax,
    );
    for (final body in _bodies.values) {
      body.applyLinearImpulse(Vector2(change / _scale * body.mass, 0));
    }
    _moving = Duration.zero;
  }

  void advance(Duration elapsed) {
    _pending += elapsed;
    var steps = 0;
    while (_pending >= AppMotion.smashStep &&
        steps < AppMotion.smashMaxStepsPerFrame) {
      _world.stepDt(
        AppMotion.smashStep.inMicroseconds / Duration.microsecondsPerSecond,
      );
      _pending -= AppMotion.smashStep;
      _moving += AppMotion.smashStep;
      steps++;
    }
    if (_pending >= AppMotion.smashStep) _pending = Duration.zero;
    if (_moving >= AppMotion.smashMaxDuration) freeze();
  }

  void freeze() {
    for (final body in _bodies.values) {
      body
        ..linearVelocity = Vector2.zero()
        ..angularVelocity = 0
        ..setAwake(false);
    }
  }

  void _impact(Contact contact) {
    if (!_armed) return;
    final manifold = WorldManifold();
    contact.getWorldManifold(manifold);
    final point = manifold.points.first;
    final approach =
        (contact.bodyB.linearVelocityFromWorldPoint(point) -
                contact.bodyA.linearVelocityFromWorldPoint(point))
            .dot(manifold.normal)
            .abs();
    if (approach * _scale < AppMotion.smashImpactSpeed) return;
    _armed = false;
    _onImpact?.call();
  }

  void _wall(Rect rect) {
    _world
        .createBody(BodyDef(position: _meters(rect.center)))
        .createFixture(
          FixtureDef(
            PolygonShape()
              ..setAsBoxXY(rect.width / 2 / _scale, rect.height / 2 / _scale),
            friction: AppMotion.smashFriction,
          ),
        );
  }

  static const _wallBit = 1;

  static int _layerBit(int layer) =>
      _wallBit << (1 + layer % AppMotion.smashLayers);

  static Vector2 _meters(Offset pixels) =>
      Vector2(pixels.dx / _scale, pixels.dy / _scale);

  static Offset _pixels(Vector2 meters) =>
      Offset(meters.x * _scale, meters.y * _scale);
}

class _ImpactListener extends ContactListener {
  new(this._world);

  final ScatterWorld _world;

  @override
  void beginContact(Contact contact) => _world._impact(contact);
}
