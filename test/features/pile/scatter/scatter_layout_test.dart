import 'dart:math' as math;

import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _area = Size(393, 800);
const _floor = 700.0;

List<ScatterItem> _items(int count, {double thickness = 30}) => [
  for (var i = 0; i < count; i++) (id: 'b$i', size: Size(280, thickness)),
];

double _degrees(double radians) => radians * 180 / math.pi;

void main() {
  group('walls', () {
    test('every book fits on screen when zoomed all the way out', () {
      final walls = ScatterLayout.walls(_area);

      expect(walls.left, lessThan(0));
      expect(walls.right, greaterThan(_area.width));
      expect(
        (walls.right - walls.left) * AppMotion.smashMinZoom,
        closeTo(_area.width - 2 * AppMotion.smashFitMargin, 0.001),
      );
      expect(walls.left + walls.right, closeTo(_area.width, 0.001));
    });
  });

  test('a thicker book weighs more, from light to heavy', () {
    expect(ScatterLayout.weight(const Size(280, SpineMetrics.minThickness)), 0);
    expect(
      ScatterLayout.weight(const Size(280, SpineMetrics.heavyThickness)),
      1,
    );
    expect(
      ScatterLayout.weight(const Size(280, 28)),
      lessThan(ScatterLayout.weight(const Size(280, 42))),
    );
  });

  group('build-up', () {
    test('starts upright and ends leaning the full way', () {
      expect(ScatterLayout.windup(0), 0);
      expect(
        _degrees(ScatterLayout.windup(1)),
        closeTo(AppMotion.smashLeanDegrees, 0.001),
      );
    });

    test('trembles on the way over', () {
      final angles = [
        for (var i = 0; i <= 20; i++) ScatterLayout.windup(i / 20),
      ];
      var turns = 0;
      for (var i = 2; i < angles.length; i++) {
        final before = angles[i - 1] - angles[i - 2];
        final now = angles[i] - angles[i - 1];
        if (before.sign != now.sign) turns++;
      }
      expect(turns, greaterThan(2));
    });

    test('leans the pile around its bottom corner', () {
      const pivot = Offset(336, _floor);

      final corner = ScatterLayout.lean(
        (center: pivot, angle: 0),
        pivot: pivot,
        angle: 0.1,
      );
      final top = ScatterLayout.lean(
        (center: const Offset(196, 200), angle: 0.02),
        pivot: pivot,
        angle: 0.1,
      );

      expect(corner.center, pivot);
      expect(top.angle, closeTo(0.12, 1e-9));
      expect(top.center.dx, greaterThan(196));
      expect(
        (top.center - pivot).distance,
        closeTo((const Offset(196, 200) - pivot).distance, 1e-6),
      );
    });
  });

  test('books off the screen stack on, above the top of the pile', () {
    final above = ScatterLayout.above(_items(3), top: -10, centerX: 196);

    expect(above['b0']!.center.dy, -10 - 15);
    expect(above['b1']!.center.dy, -10 - 45);
    expect(above['b2']!.center.dy, -10 - 75);
    for (final pose in above.values) {
      expect(
        (pose.center.dx - 196).abs(),
        lessThanOrEqualTo(AppMotion.restMaxOffset),
      );
    }
  });

  test('the box around the books covers each turned book', () {
    final box = ScatterLayout.bounds([
      ((center: const Offset(100, 600), angle: 0.0), const Size(280, 30)),
      (
        (center: const Offset(500, 650), angle: math.pi / 2),
        const Size(280, 30),
      ),
    ]);

    expect(box, const Rect.fromLTRB(-40, 510, 515, 790));
    expect(ScatterLayout.bounds(const []), Rect.zero);
  });

  group('tip', () {
    const pivot = Offset(336, _floor);

    test('the pile turns over to the right around its bottom corner', () {
      final low = ScatterLayout.tip('b9', (
        center: const Offset(196, 680),
        angle: 0,
      ), pivot: pivot);
      final high = ScatterLayout.tip('b0', (
        center: const Offset(196, 500),
        angle: 0,
      ), pivot: pivot);

      expect(high.velocity.dx, greaterThan(0));
      expect(high.velocity.distance, greaterThan(low.velocity.distance));
      expect(
        high.velocity.dx,
        closeTo(AppMotion.smashTipSpin * (pivot.dy - 500), AppMotion.smashKick),
      );
    });

    test('a book far up the pile turns no faster than the longest arm', () {
      final far = ScatterLayout.tip('b0', (
        center: const Offset(196, -2000),
        angle: 0,
      ), pivot: pivot);

      expect(
        far.velocity.distance,
        lessThanOrEqualTo(
          AppMotion.smashTipSpin * AppMotion.smashTipMaxArm +
              AppMotion.smashKick * math.sqrt2,
        ),
      );
    });

    test('each book is kicked and spun a little differently', () {
      const pose = (center: Offset(196, 500), angle: 0.0);
      final tips = [
        for (final id in ['a', 'b', 'c', 'd'])
          ScatterLayout.tip(id, pose, pivot: pivot),
      ];
      final turning = Offset(
        -AppMotion.smashTipSpin * (pose.center.dy - pivot.dy),
        AppMotion.smashTipSpin * (pose.center.dx - pivot.dx),
      );

      expect({for (final tip in tips) tip.spin}.length, greaterThan(1));
      expect({for (final tip in tips) tip.velocity}.length, greaterThan(1));
      for (final tip in tips) {
        expect(
          (tip.spin - AppMotion.smashTipSpin).abs(),
          lessThanOrEqualTo(AppMotion.smashSpinJitter),
        );
        final kick = tip.velocity - turning;
        expect(kick.dx.abs(), lessThanOrEqualTo(AppMotion.smashKick));
        expect(kick.dy, inInclusiveRange(-AppMotion.smashKick, 0));
      }
    });
  });

  test('books are spread over the depth layers, the same every time', () {
    final layers = [
      for (final item in _items(30)) ScatterLayout.layer(item.id),
    ];

    expect(layers.toSet(), {
      for (var layer = 0; layer < AppMotion.smashLayers; layer++) layer,
    });
    expect(layers, [
      for (final item in _items(30)) ScatterLayout.layer(item.id),
    ]);
  });

  test('a new book drops in from above what is on screen', () {
    for (final item in _items(20)) {
      final pose = ScatterLayout.drop(item, left: -50, right: 500, top: -20);

      expect(pose.center.dy + 15, lessThan(-20));
      expect(pose.center.dx - 140, greaterThanOrEqualTo(-50));
      expect(pose.center.dx + 140, lessThanOrEqualTo(500));
      expect(
        _degrees(pose.angle).abs(),
        lessThanOrEqualTo(AppMotion.smashDropRotationDegrees),
      );
    }
  });

  group('grid', () {
    test('stands the books up in rows from the floor', () {
      final grid = ScatterLayout.grid(
        _items(3),
        left: AppMotion.smashGridGap,
        right: _area.width,
        floor: _floor,
        rowHeight: 280,
      );

      for (final pose in grid.values) {
        expect(
          (_degrees(pose.angle) - 90).abs(),
          lessThanOrEqualTo(AppMotion.smashGridMaxRotationDegrees),
        );
        expect(pose.center.dy, _floor - 140);
      }
      expect(grid['b0']!.center.dx, AppMotion.smashGridGap + 15);
      expect(
        grid['b1']!.center.dx - grid['b0']!.center.dx,
        30 + AppMotion.smashGridGap,
      );
    });

    test('starts a new row when the row is full', () {
      final grid = ScatterLayout.grid(
        _items(12),
        left: AppMotion.smashGridGap,
        right: _area.width,
        floor: _floor,
        rowHeight: 280,
      );
      final rows = grid.values.map((pose) => pose.center.dy).toSet();

      expect(rows, hasLength(2));
      for (final pose in grid.values) {
        expect(pose.center.dx + 15, lessThanOrEqualTo(_area.width));
      }
    });

    test('keeps stacking rows for as many books as there are', () {
      final grid = ScatterLayout.grid(
        _items(60),
        left: AppMotion.smashGridGap,
        right: _area.width,
        floor: _floor,
        rowHeight: 280,
      );

      expect(grid, hasLength(60));
      expect(
        grid.values.map((pose) => pose.center.dy).toSet().length,
        greaterThan(2),
      );
    });

    test('starts at the left edge it is given', () {
      final grid = ScatterLayout.grid(
        _items(1),
        left: -200,
        right: _area.width,
        floor: _floor,
        rowHeight: 280,
      );

      expect(grid['b0']!.center.dx - 15, -200);
    });

    test('has nothing to place for no books', () {
      expect(
        ScatterLayout.grid(
          [],
          left: 0,
          right: _area.width,
          floor: _floor,
          rowHeight: 280,
        ),
        isEmpty,
      );
    });
  });

  test('stores positions as a share of the area, so a resize keeps them', () {
    const pose = (center: Offset(196.5, 400), angle: 0.4);

    final stored = ScatterLayout.stored('b0', pose, _area);

    expect(
      stored,
      const ScatterPosition(bookId: 'b0', x: 0.5, y: 0.5, angle: 0.4),
    );
    expect(ScatterLayout.restored(stored, _area), pose);
    expect(
      ScatterLayout.restored(stored, const Size(400, 1000)).center,
      const Offset(200, 500),
    );
  });

  test('a book off the screen keeps its place after a round trip', () {
    const pose = (center: Offset(-180, 690), angle: 3.1);

    final back = ScatterLayout.restored(
      ScatterLayout.stored('b0', pose, _area),
      _area,
    );

    expect(back.center.dx, closeTo(-180, 1e-9));
    expect(back.center.dy, closeTo(690, 1e-9));
    expect(back.angle, 3.1);
  });
}
