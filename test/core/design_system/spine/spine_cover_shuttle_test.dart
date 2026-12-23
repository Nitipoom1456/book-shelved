import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_cover_shuttle.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _book = Book(
  id: 'dune',
  title: 'Dune',
  authors: const ['Frank Herbert'],
  status: BookStatus.dong,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026),
  spineColor: 0xFF3F4A6B,
);

const _spine = Size(280, 32);
const _cover = Size(200, 300);

Future<void> _pumpAt(WidgetTester tester, double t, {double age = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Center(
        child: SizedBox.fromSize(
          size: Size.lerp(_spine, _cover, t),
          child: SpineCoverShuttle(
            book: _book,
            animation: AlwaysStoppedAnimation(t),
            spineSize: _spine,
            coverSize: _cover,
            age: age,
          ),
        ),
      ),
    ),
  );
}

double _angle(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find
        .descendant(
          of: find.byType(SpineCoverShuttle),
          matching: find.byType(Transform),
        )
        .first,
  );
  return math.atan2(
    transform.transform.entry(1, 0),
    transform.transform.entry(0, 0),
  );
}

Size _face(WidgetTester tester) => tester.getSize(
  find
      .descendant(of: find.byType(ClipRRect), matching: find.byType(SizedBox))
      .first,
);

double _coverOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.descendant(
        of: find.byType(SpineCoverShuttle),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

BoundSpinePainter _spinePainter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(RotatedBox),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as BoundSpinePainter;

void main() {
  testWidgets('starts as the spine, turned to lie flat', (tester) async {
    await _pumpAt(tester, 0);

    expect(_angle(tester), closeTo(-math.pi / 2, 1e-9));
    expect(_face(tester), Size(_spine.height, _spine.width));
    expect(_coverOpacity(tester), 0);
  });

  testWidgets('ends as the upright cover', (tester) async {
    await _pumpAt(tester, 1);

    expect(_angle(tester), closeTo(0, 1e-9));
    expect(_face(tester), _cover);
    expect(_coverOpacity(tester), 1);
  });

  testWidgets('holds the spine color until 30 %', (tester) async {
    await _pumpAt(tester, 0.3);

    expect(_coverOpacity(tester), 0);
  });

  testWidgets('cross-fades the cover in between 30 % and 70 %', (tester) async {
    await _pumpAt(tester, 0.5);
    expect(_coverOpacity(tester), closeTo(0.5, 1e-9));

    await _pumpAt(tester, 0.7);
    expect(_coverOpacity(tester), 1);
  });

  testWidgets('wipes the dust and fading off on the way', (tester) async {
    await _pumpAt(tester, 0);
    expect(_spinePainter(tester).age, 1);

    await _pumpAt(tester, 0.35);
    expect(_spinePainter(tester).age, closeTo(0.5, 1e-9));

    await _pumpAt(tester, 0.7);
    expect(_spinePainter(tester).age, 0);
  });

  testWidgets('keeps the edge of a white spine in flight', (tester) async {
    await _pumpAt(tester, 0);
    expect(_spinePainter(tester).edge, AppColors.light.borderCover);
  });
}
