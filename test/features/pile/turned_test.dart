import 'dart:math' as math;

import 'package:book_shelved/features/pile/widgets/turned.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const end = SpineEnd(
    board: 2,
    size: Size(280, 30),
    cover: Color(0xFF3F4A6B),
    pages: Color(0xFFF2E8D0),
  );
  const width = 280.0;
  const height = 30.0;
  final depth = end.depth;

  Offset spinePoint(double angle, Offset point) {
    const center = Offset(width / 2, height / 2);
    final matrix = Matrix4.translationValues(center.dx, center.dy, 0)
      ..multiply(Turned.turn(angle))
      ..multiply(Matrix4.translationValues(-center.dx, -center.dy, 0));
    return MatrixUtils.transformPoint(matrix, point);
  }

  Offset facePoint(double angle, Offset local) {
    final left = angle > 0 ? width : -depth;
    return MatrixUtils.transformPoint(Turned.endFace(angle, end), local) +
        Offset(left, 0);
  }

  double tall(Offset Function(double y) at) => at(height).dy - at(0).dy;

  for (final degrees in [20.0, -20.0, 35.0, -35.0]) {
    final angle = degrees * math.pi / 180;
    final right = angle > 0;
    final hingeX = right ? 0.0 : depth;
    final farX = right ? depth : 0.0;
    final endX = right ? width : 0.0;

    group('turned $degrees°', () {
      test('the near end of the spine grows, the far end shrinks', () {
        final near = tall((y) => spinePoint(angle, Offset(endX, y)));
        final far = tall((y) => spinePoint(angle, Offset(width - endX, y)));
        expect(near, greaterThan(far));
      });

      test('the end face hinges on the near end of the spine', () {
        for (final y in [0.0, height]) {
          final face = facePoint(angle, Offset(hingeX, y));
          final spine = spinePoint(angle, Offset(endX, y));
          expect(face.dx, closeTo(spine.dx, 0.01));
          expect(face.dy, closeTo(spine.dy, 0.01));
        }
      });

      test('the end face reaches outward and away, never over the spine', () {
        final hinge = facePoint(angle, Offset(hingeX, height / 2)).dx;
        final far = facePoint(angle, Offset(farX, height / 2)).dx;
        expect(right ? far > hinge : far < hinge, isTrue);
        final hingeTall = tall((y) => facePoint(angle, Offset(hingeX, y)));
        final farTall = tall((y) => facePoint(angle, Offset(farX, y)));
        expect(farTall, lessThan(hingeTall));
      });

      test('the end face shows a slice that grows with the angle', () {
        double slice(double turn) =>
            (facePoint(turn, Offset(farX, height / 2)).dx -
                    facePoint(turn, Offset(hingeX, height / 2)).dx)
                .abs();
        expect(slice(angle), greaterThan(slice(angle / 2)));
        expect(slice(angle / 2), greaterThan(0));
      });
    });
  }

  test('at rest the spine is drawn with no transform at all', () {
    for (final angle in [0.0, 1e-36, -1e-6]) {
      expect(MatrixUtils.getAsTranslation(Turned.turn(angle)), Offset.zero);
    }
    expect(MatrixUtils.getAsTranslation(Turned.turn(0.1)), isNull);
  });

  test('shows the end face only once it turns toward you', () {
    for (var degrees = -35; degrees <= 35; degrees++) {
      if (degrees == 0) continue;
      final angle = degrees * math.pi / 180;
      final right = angle > 0;
      final hinge = facePoint(angle, Offset(right ? 0 : depth, height / 2)).dx;
      final far = facePoint(angle, Offset(right ? depth : 0, height / 2)).dx;
      final outward = right ? far > hinge : far < hinge;
      expect(Turned.showsEnd(angle, end.size), outward, reason: '$degrees°');
    }
    expect(Turned.showsEnd(3 * math.pi / 180, end.size), isFalse);
    expect(Turned.showsEnd(20 * math.pi / 180, end.size), isTrue);
  });

  testWidgets('draws no end face while it faces away', (tester) async {
    Future<void> pumpTurned(double degrees) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.fromSize(
            size: end.size,
            child: Turned(
              angle: degrees * math.pi / 180,
              end: end,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );

    await pumpTurned(3);
    expect(find.byType(IgnorePointer), findsNothing);

    await pumpTurned(20);
    expect(find.byType(IgnorePointer), findsOneWidget);
  });

  testWidgets('the end face has an edge when the spine has one', (
    tester,
  ) async {
    const ink = Color(0x3D1C1A17);
    Future<void> pumpEnd(Color? edge) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Turned(
            angle: 20 * math.pi / 180,
            end: SpineEnd(
              board: end.board,
              size: end.size,
              cover: end.cover,
              pages: end.pages,
              edge: edge,
            ),
            child: SizedBox.fromSize(size: end.size),
          ),
        ),
      ),
    );
    final face = find.byType(CustomPaint);
    final edged = paints
      ..rect()
      ..rect()
      ..rect()
      ..rect(color: ink, style: PaintingStyle.stroke);

    await pumpEnd(null);
    expect(face, isNot(edged));
    await pumpEnd(ink);
    expect(face, edged);
  });
}
