import 'package:book_shelved/features/spine_photo/spine_imaging.dart';
import 'package:book_shelved/features/spine_photo/spine_quad.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'spine_photo_kit.dart';

const _guide = Rect.fromLTWH(390, 340, 310, 1300);

Matcher _near(SpineQuad quad, double distance) => predicate<SpineQuad?>(
  (found) =>
      found != null &&
      Iterable<int>.generate(
        4,
      ).every((i) => (found.corners[i] - quad.corners[i]).distance <= distance),
  'has every corner within $distance px of ${quad.corners}',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('finding the spine', () {
    test('traces a skewed spine on a plain table', () async {
      expect(
        await SpineImaging.find(shelfPhoto(), _guide),
        _near(skewedSpine, 14),
      );
    });

    test('traces a spine that is close to the table in colour', () async {
      final photo = shelfPhoto(cover: const Color(0xFFC2B59E));

      expect(await SpineImaging.find(photo, _guide), _near(skewedSpine, 18));
    });

    test('picks the framed spine between its neighbours', () async {
      expect(
        await SpineImaging.find(shelfPhoto(neighbours: true), _guide),
        _near(skewedSpine, 20),
      );
    });

    test('traces a dark spine on a dark table', () async {
      final photo = shelfPhoto(
        cover: const Color(0xFF1B1B22),
        table: const Color(0xFF3A3430),
      );

      expect(await SpineImaging.find(photo, _guide), _near(skewedSpine, 18));
    });

    test('finds nothing on an empty table', () async {
      expect(await SpineImaging.find(shelfPhoto(spine: null), _guide), isNull);
    });

    test('finds nothing on noise', () async {
      expect(
        await SpineImaging.find(shelfPhoto(spine: null, grain: 60), _guide),
        isNull,
      );
    });
  });

  group('straightening', () {
    test('maps the four corners onto an upright rectangle', () {
      final size = skewedSpine.fitted(SpineImaging.maxHeight);
      final matrix = skewedSpine.straightenTo(size);
      final corners = [
        for (final corner in skewedSpine.corners)
          MatrixUtils.transformPoint(matrix, corner),
      ];

      expect(size.height, SpineImaging.maxHeight);
      for (final (i, corner) in [
        Offset.zero,
        Offset(size.width, 0),
        Offset(size.width, size.height),
        Offset(0, size.height),
      ].indexed) {
        expect((corners[i] - corner).distance, lessThan(1e-6));
      }
    });

    test('leaves only the spine in the picture', () async {
      const cover = Color(0xFF8E2F2F);
      final cropped = await SpineImaging.straighten(
        shelfPhoto(grain: 0),
        skewedSpine,
      );
      final rgba = (await cropped.toByteData())!;
      Color at(int x, int y) {
        final pixel = rgba.getUint32((y * cropped.width + x) * 4);
        return Color((pixel >> 8) | (pixel & 0xff) << 24);
      }

      for (final (x, y) in [
        (3, 3),
        (cropped.width - 4, 3),
        (3, cropped.height - 4),
        (cropped.width - 4, cropped.height - 4),
      ]) {
        expect(at(x, y), cover);
      }
    });

    test('a small spine is not blown up', () {
      expect(
        SpineQuad.rect(const Rect.fromLTWH(0, 0, 30, 200)).fitted(800),
        const Size(30, 200),
      );
    });
  });

  group('from the screen to the photo', () {
    test('a preview that fills the height keeps the guide in place', () {
      final guide = SpineImaging.onPhoto(
        const Rect.fromLTWH(139, 100, 112, 544),
        view: const Size(390, 844),
        photo: photoSize,
      );

      expect(guide.center.dx, closeTo(540, 1e-9));
      expect(guide.height, closeTo(544 * 1920 / 844, 1e-9));
      expect(guide.top, closeTo(100 * 1920 / 844, 1e-9));
    });

    test('a photo with a wider field is cropped the same way', () {
      final guide = SpineImaging.onPhoto(
        const Rect.fromLTWH(139, 100, 112, 544),
        view: const Size(390, 844),
        photo: const Size(1440, 1920),
      );

      expect(guide.center.dx, closeTo(720, 1e-9));
      expect(guide.width, closeTo(112 * 1920 / 844, 1e-9));
    });
  });

  test('a photo survives being saved and read back', () async {
    final image = shelfPhoto(size: const Size(108, 192), spine: null);

    final decoded = await SpineImaging.decode(await SpineImaging.png(image));

    expect(SpineImaging.sizeOf(decoded), const Size(108, 192));
  });
}
