import 'dart:ui' show lerpDouble;

import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart';

typedef Landing = ({String id, Offset at, double speed});

typedef Walls = ({double left, double right});

class ScatterWorld {
  new({
    required this.area,
    required this.floor,
    required this.walls,
    this._onLanding,
  }) : _world = World(Vector2(0, AppMotion.smashGravity / _scale)) {
    _world.setContactListener(_LandingListener(this));
    final reach = area.width + walls.right - walls.left;
    final sky = -area.height * _skyScreens;
    _wall(
      Rect.fromLTRB(
        walls.left - reach,
        floor,
        walls.right + reach,
        floor + area.height,
      ),
    );
    _wall(Rect.fromLTRB(walls.left - area.width, sky, walls.left, floor));
    _wall(Rect.fromLTRB(walls.right, sky, walls.right + area.width, floor));
  }

  static const double _scale = AppMotion.smashPixelsPerMeter;
  static const _skyScreens = 10;

  final Size area;
  final double floor;
  final Walls walls;
  final World _world;
  final _bodies = <String, Body>{};
  final _cheap = <String>{};
  final _awaiting = <String>{};
  final ValueChanged<Landing>? _onLanding;
  Duration _pending = Duration.zero;
  Duration _moving = Duration.zero;

  Iterable<String> get ids => _bodies.keys;

  int get length => _bodies.length;

  int get simulated => _bodies.length - _cheap.length;

  bool contains(String id) => _bodies.containsKey(id);

  bool isCheap(String id) => _cheap.contains(id);

  bool get isSettled => _bodies.values.every((body) => !body.isAwake);

  void add(
    String id,
    Size size,
    ScatterPose pose, {
    Offset velocity = Offset.zero,
    double spin = 0,
    int layer = 0,
    bool awake = true,
    double weight = 0.5,
    bool cheap = false,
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
            linearDamping: lerpDouble(
              AppMotion.smashLinearDampingLight,
              AppMotion.smashLinearDampingHeavy,
              weight,
            )!,
            angularDamping: AppMotion.smashAngularDamping,
            isAwake: awake,
            userData: id,
          ),
        )..createFixture(
          FixtureDef(
            PolygonShape()
              ..setAsBoxXY(size.width / 2 / _scale, size.height / 2 / _scale),
            density: 1,
            friction: lerpDouble(
              AppMotion.smashFrictionLight,
              AppMotion.smashFrictionHeavy,
              weight,
            )!,
            restitution: lerpDouble(
              AppMotion.smashRestitutionLight,
              AppMotion.smashRestitutionHeavy,
              weight,
            )!,
            filter: Filter()
              ..categoryBits = cheap ? _cheapBit : _layerBit(layer)
              ..maskBits = cheap ? _wallBit : _layerBit(layer) | _wallBit,
          ),
        );
    _bodies[id] = body;
    if (cheap) _cheap.add(id);
    if (awake) _moving = Duration.zero;
  }

  void remove(String id) {
    final body = _bodies.remove(id);
    _cheap.remove(id);
    _awaiting.remove(id);
    if (body != null) _world.destroyBody(body);
  }

  ScatterPose poseOf(String id) {
    final body = _bodies[id]!;
    return (center: _pixels(body.position), angle: body.angle);
  }

  void arm() => _awaiting.addAll([
    for (final MapEntry(key: id, value: body) in _bodies.entries)
      if (body.isAwake) id,
  ]);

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
    _awaiting.clear();
  }

  void _contact(Contact contact) {
    if (_awaiting.isEmpty) return;
    final a = contact.bodyA.userData;
    final b = contact.bodyB.userData;
    if (!_awaiting.contains(a) && !_awaiting.contains(b)) return;
    final manifold = WorldManifold();
    contact.getWorldManifold(manifold);
    final point = manifold.points.first;
    final approach =
        (contact.bodyB.linearVelocityFromWorldPoint(point) -
                contact.bodyA.linearVelocityFromWorldPoint(point))
            .dot(manifold.normal)
            .abs() *
        _scale;
    if (approach < AppMotion.smashImpactSpeed) return;
    for (final id in [a, b]) {
      if (id is String && _awaiting.remove(id)) {
        _onLanding?.call((id: id, at: _pixels(point), speed: approach));
      }
    }
  }

  void _wall(Rect rect) {
    _world
        .createBody(BodyDef(position: _meters(rect.center)))
        .createFixture(
          FixtureDef(
            PolygonShape()
              ..setAsBoxXY(rect.width / 2 / _scale, rect.height / 2 / _scale),
            friction: AppMotion.smashFrictionHeavy,
            filter: Filter()..categoryBits = _wallBit,
          ),
        );
  }

  static const _wallBit = 1;
  static const int _cheapBit = _wallBit << (1 + AppMotion.smashLayers);

  static int _layerBit(int layer) =>
      _wallBit << (1 + layer % AppMotion.smashLayers);

  static Vector2 _meters(Offset pixels) =>
      Vector2(pixels.dx / _scale, pixels.dy / _scale);

  static Offset _pixels(Vector2 meters) =>
      Offset(meters.x * _scale, meters.y * _scale);
}

class _LandingListener extends ContactListener {
  new(this._world);

  final ScatterWorld _world;

  @override
  void beginContact(Contact contact) => _world._contact(contact);
}
