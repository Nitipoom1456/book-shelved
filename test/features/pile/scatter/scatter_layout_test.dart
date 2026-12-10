import 'dart:math' as math;

import 'package:book_shelved/core/data/pile.dart';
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
  group('heap', () {
    test('shows only the end of each book at the left edge', () {
      final heap = ScatterLayout.heap(_items(3), top: _floor);

      for (final pose in heap.values) {
        expect(pose.center.dx + 140, AppMotion.smashHeapReveal);
        expect(ScatterLayout.isHeap(pose), isTrue);
        expect(
          _degrees(pose.angle).abs(),
          lessThanOrEqualTo(AppMotion.smashHeapMaxRotationDegrees),
        );
      }
    });

    test('piles up from the floor, each book overlapping the one below', () {
      final heap = ScatterLayout.heap(_items(3), top: _floor);

      expect(heap['b0']!.center.dy, _floor - 15);
      expect(
        heap['b0']!.center.dy - heap['b1']!.center.dy,
        30 * AppMotion.smashHeapOverlap,
      );
      expect(
        heap['b1']!.center.dy - heap['b2']!.center.dy,
        30 * AppMotion.smashHeapOverlap,
      );
    });

    test('a new book continues the heap where it stopped', () {
      final first = ScatterLayout.heap(_items(2), top: _floor);
      final top = ScatterLayout.heapTop([
        for (final pose in first.values) (pose, const Size(280, 30)),
      ], floor: _floor);

      final next = ScatterLayout.heap([
        (id: 'b2', size: const Size(280, 30)),
      ], top: top);

      expect(
        next['b2']!.center.dy,
        ScatterLayout.heap(_items(3), top: _floor)['b2']!.center.dy,
      );
    });

    test('an empty heap starts at the floor and takes no room', () {
      expect(ScatterLayout.heapTop([], floor: _floor), _floor);
      expect(ScatterLayout.heapRect([], floor: _floor), isNull);
    });

    test('takes the room the books on it need', () {
      final heap = ScatterLayout.heap(_items(3), top: _floor);

      final rect = ScatterLayout.heapRect([
        for (final pose in heap.values) (pose, const Size(280, 30)),
      ], floor: _floor)!;

      expect(rect.right, AppMotion.smashHeapReveal);
      expect(rect.bottom, _floor);
      expect(rect.top, heap['b2']!.center.dy - 15);
      expect(rect.left, -280);
    });
  });

  group('tip', () {
    const pivot = Offset(336, _floor);

    test('the pile turns over to the right around its bottom corner', () {
      final low = ScatterLayout.tip('b9', (
        center: const Offset(196, 680),
        angle: 0,
      ), pivot: pivot);
      final high = ScatterLayout.tip('b0', (
        center: const Offset(196, 200),
        angle: 0,
      ), pivot: pivot);

      expect(high.velocity.dx, greaterThan(0));
      expect(high.velocity.distance, greaterThan(low.velocity.distance));
      expect(
        high.velocity.dx,
        closeTo(AppMotion.smashTipSpin * (pivot.dy - 200), AppMotion.smashKick),
      );
    });

    test('each book is kicked and spun a little differently', () {
      const pose = (center: Offset(196, 200), angle: 0.0);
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

  test('a new book drops in from above the scatter, inside the walls', () {
    for (final item in _items(20)) {
      final pose = ScatterLayout.drop(item, area: _area);

      expect(pose.center.dy + 15, lessThan(0));
      expect(pose.center.dx - 140, greaterThanOrEqualTo(0));
      expect(pose.center.dx + 140, lessThanOrEqualTo(_area.width));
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
        area: _area,
        floor: _floor,
        left: AppMotion.smashGridGap,
        rowHeight: 280,
      );

      for (final pose in grid.values) {
        expect(
          (_degrees(pose.angle) + 90).abs(),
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
        area: _area,
        floor: _floor,
        left: AppMotion.smashGridGap,
        rowHeight: 280,
      );
      final rows = grid.values.map((pose) => pose.center.dy).toSet();

      expect(rows, hasLength(2));
      for (final pose in grid.values) {
        expect(pose.center.dx + 15, lessThanOrEqualTo(_area.width));
      }
    });

    test('leaves out the books that do not fit', () {
      final grid = ScatterLayout.grid(
        _items(60),
        area: _area,
        floor: _floor,
        left: AppMotion.smashGridGap,
        rowHeight: 280,
      );

      expect(grid.length, lessThan(60));
      for (final pose in grid.values) {
        expect(pose.center.dy - 140, greaterThanOrEqualTo(0));
      }
    });

    test('keeps clear of the heap', () {
      final grid = ScatterLayout.grid(
        _items(1),
        area: _area,
        floor: _floor,
        left: AppMotion.smashHeapReveal + AppMotion.smashGridGap,
        rowHeight: 280,
      );

      expect(
        grid['b0']!.center.dx - 15,
        AppMotion.smashHeapReveal + AppMotion.smashGridGap,
      );
    });

    test('has nothing to place for no books', () {
      expect(
        ScatterLayout.grid(
          [],
          area: _area,
          floor: _floor,
          left: 0,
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

  test('a heap book stays on the heap after a round trip', () {
    final pose = ScatterLayout.heap(_items(1), top: _floor)['b0']!;

    final back = ScatterLayout.restored(
      ScatterLayout.stored('b0', pose, _area),
      _area,
    );

    expect(ScatterLayout.isHeap(back), isTrue);
  });
}
