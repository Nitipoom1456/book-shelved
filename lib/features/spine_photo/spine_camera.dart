import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

class SpineCameraDenied implements Exception {
  const new();
}

class SpineCameraFailed implements Exception {
  const new();
}

abstract interface class SpineCamera {
  Future<void> open();

  Widget preview(BuildContext context);

  Future<Uint8List> shoot();

  Future<void> close();
}

class PluginSpineCamera implements SpineCamera {
  static const _denied = {
    'CameraAccessDenied',
    'CameraAccessDeniedWithoutPrompt',
    'CameraAccessRestricted',
  };

  CameraController? _controller;

  @override
  Future<void> open() async {
    await close();
    try {
      final cameras = await availableCameras();
      final camera =
          cameras
              .where((c) => c.lensDirection == CameraLensDirection.back)
              .firstOrNull ??
          cameras.firstOrNull;
      if (camera == null) throw const SpineCameraFailed();
      final controller = CameraController(
        camera,
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
    } on CameraException catch (e) {
      await close();
      if (_denied.contains(e.code)) throw const SpineCameraDenied();
      throw const SpineCameraFailed();
    }
  }

  @override
  Widget preview(BuildContext context) {
    final controller = _controller;
    final size = controller?.value.previewSize;
    if (controller == null || size == null) return const SizedBox.expand();
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: portrait ? size.shortestSide : size.longestSide,
          height: portrait ? size.longestSide : size.shortestSide,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  @override
  Future<Uint8List> shoot() async {
    final controller = _controller;
    if (controller == null) throw const SpineCameraFailed();
    try {
      return await (await controller.takePicture()).readAsBytes();
    } on CameraException {
      throw const SpineCameraFailed();
    }
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
