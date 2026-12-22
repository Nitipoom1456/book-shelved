import 'dart:typed_data';

import 'package:book_shelved/features/spine_photo/spine_camera.dart';
import 'package:book_shelved/features/spine_photo/spine_capture_cubit.dart';
import 'package:book_shelved/features/spine_photo/spine_imaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';
import 'spine_photo_kit.dart';

const _view = Size(390, 844);
const _guide = Rect.fromLTWH(139, 150, 112, 544);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSpineCamera camera;
  late FakeSpinePhotoStore store;
  late SpineCaptureCubit cubit;

  setUp(() {
    camera = FakeSpineCamera();
    store = FakeSpinePhotoStore();
    cubit = SpineCaptureCubit(camera: camera, store: store);
  });
  tearDown(() => cubit.close());

  Future<void> shoot() => cubit.shoot(guide: _guide, view: _view);

  test('opens onto the live camera', () async {
    await cubit.open();

    expect(cubit.state.stage, CaptureStage.live);
  });

  test('says when the camera is not allowed or missing', () async {
    camera.openError = const SpineCameraDenied();
    await cubit.open();
    expect(cubit.state.stage, CaptureStage.denied);

    camera.openError = const SpineCameraFailed();
    await cubit.open();
    expect(cubit.state.stage, CaptureStage.unavailable);
  });

  test('crops the spine and saves it under the name it returns', () async {
    camera.photo = await pngOf(shelfPhoto());
    await cubit.open();
    await shoot();

    expect(cubit.state.stage, CaptureStage.result);
    expect(cubit.state.found, isTrue);
    expect(
      cubit.state.cropped!.height,
      lessThanOrEqualTo(SpineImaging.maxHeight),
    );
    expect(camera.closed, 1);

    await cubit.use();
    expect(cubit.state.stage, CaptureStage.saved);
    expect(store.saved.keys, [cubit.state.savedAs]);
  });

  test('asks for the corners when there is no spine to find', () async {
    camera.photo = await pngOf(shelfPhoto(spine: null));
    await cubit.open();
    await shoot();

    expect(cubit.state.stage, CaptureStage.adjusting);
    expect(cubit.state.found, isFalse);

    final before = cubit.state.quad!;
    cubit.moveCorner(0, const Offset(12, 30));
    expect(cubit.state.quad!.topLeft, before.topLeft + const Offset(12, 30));

    await cubit.crop();
    expect(cubit.state.stage, CaptureStage.result);
  });

  test('corners stay inside the photo and never cross', () async {
    camera.photo = await pngOf(shelfPhoto());
    await cubit.open();
    await shoot();
    cubit
      ..adjust()
      ..moveCorner(0, const Offset(-5000, 0));
    expect(cubit.state.quad!.topLeft.dx, cubit.state.area.left);

    final before = cubit.state.quad;
    cubit.moveCorner(0, const Offset(5000, 5000));
    expect(cubit.state.quad, before);
  });

  test('a photo that fails goes back to the camera and says so', () async {
    await cubit.open();
    camera.shootError = const SpineCameraFailed();
    await shoot();
    expect(cubit.state.stage, CaptureStage.live);
    expect(cubit.state.failed, isTrue);

    camera
      ..shootError = null
      ..photo = Uint8List.fromList([1, 2, 3]);
    await shoot();
    expect(cubit.state.stage, CaptureStage.live);
    expect(cubit.state.failed, isTrue);
  });

  test('lets go of the camera in the background', () async {
    await cubit.open();
    await cubit.pause();
    expect(camera.closed, 1);

    await cubit.resume();
    expect(camera.opened, 2);
    expect(cubit.state.stage, CaptureStage.live);
  });

  test('coming back from the permission dialog does not ask again', () async {
    camera.openError = const SpineCameraDenied();
    await cubit.open();
    await cubit.pause();
    await cubit.resume();

    expect(camera.opened, 1);
    expect(cubit.state.stage, CaptureStage.denied);
  });

  test('closes the camera with the page', () async {
    await cubit.open();
    await cubit.close();

    expect(camera.closed, 1);
  });
}
