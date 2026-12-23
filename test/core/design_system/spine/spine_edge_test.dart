import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/spine_photo.dart';

const _white = 0xFFFBF8F3;
const _navy = 0xFF3F4A6B;

Book _book(int color, {BookStatus status = BookStatus.dong, String? photo}) =>
    Book(
      id: 'b',
      title: 'Dune',
      authors: const ['Frank Herbert'],
      status: status,
      pileId: 'main',
      addedAt: DateTime.utc(2026),
      spineColor: color,
      spinePhoto: photo,
    );

Future<void> _pump(
  WidgetTester tester,
  Book book, {
  ThemeData? theme,
  double age = 0,
  bool detailed = true,
}) async {
  final photos = SpinePhotos((_) async => titledSpine());
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Center(
        child: SpinePhotoScope(
          photos: photos,
          child: BookSpine(book: book, age: age, detailed: detailed),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

final Finder _paint = find.descendant(
  of: find.byType(BookSpine),
  matching: find.byType(CustomPaint),
);

PaintPattern get _edge => paints
  ..something(
    (method, arguments) =>
        method == #drawRRect &&
        (arguments[1] as Paint).style == PaintingStyle.stroke &&
        (arguments[1] as Paint).strokeWidth == AppSizes.hairline,
  );

void main() {
  for (final color in [0xFFFFFFFF, _white, 0xFFF3EDE3]) {
    testWidgets('a near-white spine (${color.toRadixString(16)}) gets an edge '
        'in light mode only', (tester) async {
      await _pump(tester, _book(color));
      expect(_paint, _edge);

      await _pump(tester, _book(color), theme: AppTheme.dark());
      await tester.pumpAndSettle();
      expect(_paint, isNot(_edge));
    });
  }

  testWidgets('it stays when the pile is zoomed out', (tester) async {
    await _pump(tester, _book(_white), detailed: false);
    expect(_paint, _edge);
  });

  for (final (name, color) in [
    for (final color in SpineColors.coverless) ('$color', color.toARGB32()),
    ('bright yellow', 0xFFFFE94A),
    ('tan', 0xFFE2CC98),
    ('light grey', 0xFFCDCFC9),
  ]) {
    testWidgets('$name stands out without an edge', (tester) async {
      await _pump(tester, _book(color));
      expect(_paint, isNot(_edge));
    });
  }

  testWidgets('aging never adds or removes the edge', (tester) async {
    for (final color in [
      for (final color in SpineColors.coverless) color.toARGB32(),
      0xFFCDCFC9,
      0xFFC0C0C0,
    ]) {
      await _pump(tester, _book(color), age: 1);
      expect(_paint, isNot(_edge), reason: color.toRadixString(16));
    }
    await _pump(tester, _book(_white), age: 1);
    expect(_paint, _edge);
  });

  testWidgets('a wish keeps only its dashed outline', (tester) async {
    await _pump(tester, _book(_white, status: BookStatus.wish));
    expect(_paint, isNot(_edge));
  });

  test('the edge arrives as a wish turns real', () {
    BoundSpinePainter at(double ghost) => BoundSpinePainter(
      cover: const Color(_white),
      pageBlock: AppColors.light.spinePageBlock,
      radius: 4,
      edge: AppColors.light.borderCover,
      ghost: ghost,
    );
    final full = AppColors.light.borderCover.a;

    expect(at(1).edgeInk, isNull);
    expect(at(0.5).edgeInk!.a, closeTo(full / 2, 1e-9));
    expect(at(0).edgeInk!.a, full);
    expect(at(0).shouldRepaint(at(0)), isFalse);
  });

  testWidgets('a photographed spine always gets one: its color is unknown', (
    tester,
  ) async {
    await _pump(tester, _book(_navy, photo: 'spine.png'));
    expect(_paint, _edge);
  });

  test('a changed edge repaints', () {
    BoundSpinePainter edged(Color? edge) => BoundSpinePainter(
      cover: const Color(_white),
      pageBlock: AppColors.light.spinePageBlock,
      radius: 4,
      edge: edge,
    );
    expect(
      edged(AppColors.light.borderCover)
          .shouldRepaint(edged(AppColors.dark.borderCover)),
      isTrue,
    );
  });
}
