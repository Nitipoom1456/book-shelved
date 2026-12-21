import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_camera.dart';
import 'package:book_shelved/features/pile/scatter/scatter_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const ScatterFrame _frame = (area: Size(393, 600), floor: 500, top: 64);

void main() {
  test('maps the world to the screen and back', () {
    const camera = ScatterCamera(scale: 0.5, offset: Offset(100, 250));

    expect(camera.toScreen(const Offset(200, 500)), const Offset(200, 500));
    expect(camera.toWorld(const Offset(200, 500)), const Offset(200, 500));
    expect(
      MatrixUtils.transformPoint(camera.matrix, const Offset(10, 20)),
      camera.toScreen(const Offset(10, 20)),
    );
  });

  group('fit', () {
    test('stays at 1x when every book is already on screen', () {
      final fit = ScatterCamera.fit(
        const Rect.fromLTRB(40, 380, 360, 500),
        _frame,
      );

      expect(fit, ScatterCamera.home);
    });

    test('zooms out until every book is on screen, the floor in place', () {
      const books = Rect.fromLTRB(-200, 400, 600, 500);

      final fit = ScatterCamera.fit(books, _frame);

      expect(fit.scale, lessThan(1));
      expect(
        fit.toScreen(const Offset(0, 500)).dy,
        closeTo(_frame.floor, 1e-9),
      );
      final left = fit.toScreen(books.topLeft);
      final right = fit.toScreen(books.bottomRight);
      expect(left.dx, greaterThanOrEqualTo(0));
      expect(right.dx, lessThanOrEqualTo(_frame.area.width));
      expect(left.dy, greaterThanOrEqualTo(_frame.top));
    });

    test('never needs more than the smallest zoom inside the walls', () {
      final walls = ScatterLayout.walls(_frame.area);

      final fit = ScatterCamera.fit(
        Rect.fromLTRB(walls.left, 420, walls.right, 500),
        _frame,
      );

      expect(fit.scale, greaterThanOrEqualTo(AppMotion.smashMinZoom - 1e-9));
    });
  });

  group('clamped', () {
    const books = Rect.fromLTRB(-200, 400, 600, 500);

    test('keeps the zoom between the smallest and the largest', () {
      expect(
        const ScatterCamera(scale: 0.1).clamped(books, _frame).scale,
        AppMotion.smashMinZoom,
      );
      expect(
        const ScatterCamera(scale: 9).clamped(books, _frame).scale,
        AppMotion.smashMaxZoom,
      );
    });

    test('never lifts the floor above its line', () {
      final camera = const ScatterCamera(
        scale: 2,
        offset: Offset(0, -2000),
      ).clamped(books, _frame);

      expect(
        camera.toScreen(const Offset(0, 500)).dy,
        greaterThanOrEqualTo(_frame.floor - 1e-9),
      );
    });

    test('keeps the books in reach when panned far away', () {
      final camera = const ScatterCamera(offset: Offset(5000, 0))
          .clamped(books, _frame);

      expect(camera.toScreen(books.topLeft).dx, lessThanOrEqualTo(0));
      expect(
        camera.toScreen(books.bottomRight).dx,
        greaterThanOrEqualTo(_frame.area.width),
      );
    });
  });

  test('pans only when there is more to see than the screen', () {
    const wide = Rect.fromLTRB(-200, 400, 600, 500);

    expect(ScatterCamera.home.canPan(wide, _frame), isTrue);
    expect(ScatterCamera.fit(wide, _frame).canPan(wide, _frame), isFalse);
  });

  test('zooming keeps the point under the fingers still', () {
    const focal = Offset(120, 500);
    final before = ScatterCamera.home.toWorld(focal);

    final zoomed = ScatterCamera.home.zoom(2, focal: focal);

    expect(zoomed.toWorld(focal), before);
  });
}
