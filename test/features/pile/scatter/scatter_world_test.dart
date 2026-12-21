import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_pose.dart';
import 'package:book_shelved/features/pile/scatter/scatter_world.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _area = Size(393, 800);
const _floor = 700.0;
const _spine = Size(280, 30);
const Walls _walls = (left: -100.0, right: 493.0);

void _runUntilSettled(ScatterWorld world) {
  for (var frame = 0; frame < 600 && !world.isSettled; frame++) {
    world.advance(AppMotion.smashStep);
  }
}

double _bottomOf(ScatterPose pose) => pose.center.dy + _spine.height / 2;

void main() {
  test('a book dropped from above comes to rest on the floor', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('a', _spine, (center: const Offset(196, 100), angle: 0));

    _runUntilSettled(world);

    expect(world.isSettled, isTrue);
    expect(_bottomOf(world.poseOf('a')), closeTo(_floor, 2));
    expect(world.poseOf('a').angle, closeTo(0, 0.05));
  });

  test('a book flung sideways flies off the screen, inside the walls', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('a', _spine, (
        center: const Offset(196, 400),
        angle: 0,
      ), velocity: const Offset(3000, 0));

    var furthest = 0.0;
    for (var frame = 0; frame < 600 && !world.isSettled; frame++) {
      world.advance(AppMotion.smashStep);
      final x = world.poseOf('a').center.dx;
      if (x > furthest) furthest = x;
      expect(x, inInclusiveRange(_walls.left, _walls.right));
    }

    expect(furthest, greaterThan(_area.width - _spine.width / 2));
    expect(_bottomOf(world.poseOf('a')), lessThanOrEqualTo(_floor + 2));
  });

  test('books on different layers pass through each other', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('low', _spine, (center: const Offset(196, 600), angle: 0))
      ..add('high', _spine, (
        center: const Offset(196, 300),
        angle: 0,
      ), layer: 1);

    _runUntilSettled(world);

    expect(_bottomOf(world.poseOf('low')), closeTo(_floor, 2));
    expect(_bottomOf(world.poseOf('high')), closeTo(_floor, 2));
  });

  test('books land on each other instead of passing through', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('low', _spine, (center: const Offset(196, 600), angle: 0))
      ..add('high', _spine, (center: const Offset(196, 300), angle: 0));

    _runUntilSettled(world);

    expect(
      world.poseOf('high').center.dy,
      closeTo(world.poseOf('low').center.dy - _spine.height, 3),
    );
  });

  test('a cheap book only meets the floor and the walls', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('low', _spine, (center: const Offset(196, 600), angle: 0))
      ..add('cheap', _spine, (
        center: const Offset(196, 300),
        angle: 0,
      ), cheap: true);

    _runUntilSettled(world);

    expect(world.isCheap('cheap'), isTrue);
    expect(world.simulated, 1);
    expect(_bottomOf(world.poseOf('cheap')), closeTo(_floor, 2));
  });

  test('a heavy book slides less than a light one', () {
    double slide(double weight) {
      final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
        ..add(
          'a',
          _spine,
          (center: const Offset(100, 684), angle: 0),
          velocity: const Offset(600, 0),
          weight: weight,
        );
      _runUntilSettled(world);
      return world.poseOf('a').center.dx - 100;
    }

    expect(slide(1), lessThan(slide(0)));
  });

  test('a heavy book lands at least as hard as a light one', () {
    double landing(double weight) {
      final landings = <Landing>[];
      final world =
          ScatterWorld(
              area: _area,
              floor: _floor,
              walls: _walls,
              onLanding: landings.add,
            )
            ..add('a', _spine, (
              center: const Offset(196, 100),
              angle: 0,
            ), weight: weight)
            ..arm();
      _runUntilSettled(world);
      return landings.single.speed;
    }

    expect(landing(1), greaterThanOrEqualTo(landing(0) - 1));
  });

  test('each book lands once, and only after arming', () {
    final landings = <Landing>[];
    ScatterWorld world() =>
        ScatterWorld(
            area: _area,
            floor: _floor,
            walls: _walls,
            onLanding: landings.add,
          )
          ..add('a', _spine, (center: const Offset(196, 100), angle: 0))
          ..add('b', _spine, (center: const Offset(196, 40), angle: 0));

    _runUntilSettled(world());
    expect(landings, isEmpty);

    _runUntilSettled(world()..arm());
    expect({for (final landing in landings) landing.id}, {'a', 'b'});
    expect(landings, hasLength(2));
    for (final landing in landings) {
      expect(landing.speed, greaterThanOrEqualTo(AppMotion.smashImpactSpeed));
      expect(landing.at.dy, closeTo(_floor, 40));
    }
  });

  test('a gentle touch is not a landing', () {
    final landings = <Landing>[];
    final world =
        ScatterWorld(
            area: _area,
            floor: _floor,
            walls: _walls,
            onLanding: landings.add,
          )
          ..add('a', _spine, (center: const Offset(196, 684), angle: 0))
          ..arm();

    _runUntilSettled(world);

    expect(landings, isEmpty);
  });

  test('a sleeping book stays where it was put', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('a', _spine, (
        center: const Offset(196, 300),
        angle: 0.3,
      ), awake: false)
      ..advance(const Duration(seconds: 1));

    expect(world.isSettled, isTrue);
    final pose = world.poseOf('a');
    expect(pose.center.dx, closeTo(196, 0.001));
    expect(pose.center.dy, closeTo(300, 0.001));
    expect(pose.angle, closeTo(0.3, 0.001));
  });

  test('a nudge wakes the books and pushes them sideways', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('a', _spine, (center: const Offset(196, 685), angle: 0));
    _runUntilSettled(world);
    final before = world.poseOf('a').center.dx;

    world
      ..nudge(AppMotion.smashNudgeMax)
      ..advance(AppMotion.smashStep);

    expect(world.isSettled, isFalse);
    _runUntilSettled(world);
    expect(world.poseOf('a').center.dx, greaterThan(before + 1));
  });

  test('stops moving after the longest smash', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('a', _spine, (center: const Offset(196, 100), angle: 0));

    for (
      var elapsed = Duration.zero;
      elapsed <= AppMotion.smashMaxDuration;
      elapsed += AppMotion.smashStep
    ) {
      world.advance(AppMotion.smashStep);
    }

    expect(world.isSettled, isTrue);
  });

  test('catches up on a long frame a few steps at a time', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('a', _spine, (center: const Offset(196, 100), angle: 0))
      ..advance(const Duration(seconds: 10));

    expect(world.poseOf('a').center.dy, lessThan(400));
  });

  test('remembers and forgets books', () {
    final world = ScatterWorld(area: _area, floor: _floor, walls: _walls)
      ..add('a', _spine, (center: const Offset(196, 100), angle: 0))
      ..add('b', _spine, (center: const Offset(196, 200), angle: 0))
      ..remove('a');

    expect(world.ids, ['b']);
    expect(world.contains('a'), isFalse);
    expect(world.length, 1);
  });
}
