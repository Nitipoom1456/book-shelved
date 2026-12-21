import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/features/pile/pile_layout.dart';
import 'package:flutter_test/flutter_test.dart';

const _viewport = 600.0;
const _inset = 100.0;
const _gap = 24.0;
const double _reach = _viewport / 2 - SpineMetrics.minThickness / 2;

PileLayout _layout(List<double> extents) => PileLayout(
  extents: extents,
  viewport: _viewport,
  bottomInset: _inset,
  restingGap: _gap,
);

void main() {
  group('a short pile', () {
    final layout = _layout([20, 30, 40]);

    test('rests on the floor above the bottom inset', () {
      expect(layout.top, _viewport - 90 - AppSizes.hairline - _inset);
      expect(layout.restingOffset, 0);
    });

    test('stays on the floor while the scroll moves the line down it', () {
      final maxOffset = layout.contentExtent - _viewport;
      final floorTop = layout.top + layout.pileExtent;

      expect(maxOffset, 90 - 40 / 2 - 20 / 2);
      for (final offset in [0.0, maxOffset / 2, maxOffset]) {
        expect(layout.screenY(floorTop, offset), layout.floor);
      }
      expect(layout.focusedRow(offset: 0), 0);
      expect(layout.focusedRow(offset: maxOffset), 2);
      expect(layout.lineAt(maxOffset), layout.floor - 40 / 2);
    });
  });

  group('a tall pile', () {
    final extents = List<double>.filled(40, 30);
    final layout = _layout(extents);

    test('leaves room above it so the top spine can reach the line', () {
      expect(layout.top, _reach);
      expect(layout.focusedRow(offset: 0), 0);
    });

    test('opens with the top of the pile in view', () {
      expect(layout.top - layout.restingOffset, _gap);
    });

    test(
      'lands on the floor, then the line moves down to the bottom spine',
      () {
        final maxOffset = layout.contentExtent - _viewport;
        final floorTop = layout.top + layout.pileExtent;

        expect(layout.screenY(floorTop, layout.landsAt), layout.floor);
        expect(layout.lineAt(layout.landsAt), layout.line);
        expect(layout.screenY(floorTop, maxOffset), layout.floor);
        expect(layout.lineAt(maxOffset), layout.floor - 30 / 2);
        expect(layout.focusedRow(offset: maxOffset), 39);
      },
    );

    test('keeps the content the same length while the pile is pinned', () {
      final maxOffset = layout.contentExtent - _viewport;
      for (final offset in [0.0, layout.landsAt, maxOffset - 7, maxOffset]) {
        expect(
          layout.topSpace(offset) +
              layout.pileExtent +
              AppSizes.hairline +
              layout.bottomSpace(offset),
          layout.contentExtent,
        );
      }
    });

    test('offsetFor puts a pile position on the line', () {
      final middle = layout.rowTop(20) + 15;
      final offset = layout.offsetFor(middle);

      expect(layout.screenY(middle, offset), layout.lineAt(offset));
    });

    test('rowTop is where a row starts in the scroll content', () {
      expect(layout.rowTop(0), layout.top);
      expect(layout.rowTop(3), layout.top + 90);
    });

    test('rowAt maps a content position to the row under it', () {
      expect(layout.rowAt(layout.top + 5), 0);
      expect(layout.rowAt(layout.top + 30), 1);
      expect(layout.rowAt(layout.top + 30 * 39 + 29), 39);
      expect(layout.rowAt(layout.contentExtent), 39);
    });
  });

  group('focusedRow', () {
    final layout = _layout(List<double>.filled(40, 30));
    double offsetFor(double intoPile) => layout.top + intoPile - layout.line;

    test('is the row whose bounds contain the line', () {
      expect(layout.focusedRow(offset: offsetFor(0)), 0);
      expect(layout.focusedRow(offset: offsetFor(31)), 1);
      expect(layout.focusedRow(offset: offsetFor(30 * 10 + 15)), 10);
    });

    test('keeps the current row while the line is within the slack', () {
      const slack = AppMotion.focusHysteresis;

      expect(
        layout.focusedRow(offset: offsetFor(30 + slack - 1), current: 0),
        0,
      );
      expect(layout.focusedRow(offset: offsetFor(-slack), current: 0), 0);
    });

    test('moves on once the line passes the slack', () {
      const slack = AppMotion.focusHysteresis;

      expect(
        layout.focusedRow(offset: offsetFor(30 + slack + 1), current: 0),
        1,
      );
    });

    test('ignores a current row that no longer exists', () {
      expect(layout.focusedRow(offset: offsetFor(15), current: 99), 0);
    });

    test('picks the top spine when the line is above the pile', () {
      final short = _layout([20, 30]);

      expect(short.focusedRow(offset: 0), 0);
    });

    test('skips rows that cannot be focused for the nearest one', () {
      expect(
        layout.focusedRow(
          offset: offsetFor(30 * 5 + 15),
          focusable: (r) => r != 5,
        ),
        4,
      );
      expect(
        layout.focusedRow(offset: offsetFor(15), focusable: (r) => r > 2),
        3,
      );
    });

    test('is null for an empty pile or when nothing can be focused', () {
      expect(_layout(const []).focusedRow(offset: 0), isNull);
      expect(layout.focusedRow(offset: 0, focusable: (_) => false), isNull);
    });
  });
}
