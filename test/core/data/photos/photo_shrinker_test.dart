import 'dart:math';
import 'dart:typed_data';

import 'package:book_shelved/core/data/photos/photo_shrinker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  Future<img.Image> shrunk(Uint8List photo) async =>
      img.decodeJpg((await PhotoShrinker.shrink(photo))!)!;

  img.Image noise(int width, int height) {
    final random = Random(1);
    final image = img.Image(width: width, height: height);
    for (final pixel in image) {
      pixel.setRgb(
        random.nextInt(256),
        random.nextInt(256),
        random.nextInt(256),
      );
    }
    return image;
  }

  test('the long side becomes 800 px, whichever it is', () async {
    final tall = await shrunk(
      img.encodeJpg(img.Image(width: 900, height: 1200)),
    );
    final wide = await shrunk(
      img.encodePng(img.Image(width: 1600, height: 200)),
    );

    expect((tall.width, tall.height), (600, 800));
    expect((wide.width, wide.height), (800, 100));
  });

  test('a small photo keeps its size, even a thin one', () async {
    final thin = await shrunk(img.encodePng(img.Image(width: 1, height: 90)));

    expect((thin.width, thin.height), (1, 90));
  });

  test('a photo taken sideways is turned upright', () async {
    final sideways = img.Image(width: 1000, height: 500)
      ..exif.imageIfd.orientation = 6;

    final upright = await shrunk(img.encodeJpg(sideways));

    expect((upright.width, upright.height), (400, 800));
  });

  test('see-through parts become white', () async {
    final clear = img.Image(width: 20, height: 20, numChannels: 4);

    final flat = await shrunk(img.encodePng(clear));

    expect(flat.getPixel(10, 10).r, greaterThan(250));
  });

  test('a photo full of detail stays small', () async {
    final photo = await PhotoShrinker.shrink(
      img.encodeJpg(noise(1200, 1200), quality: 95),
    );

    expect(photo!.length, lessThan(500000));
  });

  test('an ordinary photo is under 120 KB', () async {
    final textured = noise(1200, 1600);
    final photo = await PhotoShrinker.shrink(
      img.encodeJpg(img.gaussianBlur(textured, radius: 2)),
    );

    expect(photo!.length, lessThan(PhotoShrinker.targetBytes));
  });

  test('something that is not a photo gives nothing', () async {
    expect(await PhotoShrinker.shrink(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
