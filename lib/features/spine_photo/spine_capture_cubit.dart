import 'dart:async';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/spine/spine_photo_store.dart';
import 'package:book_shelved/features/spine_photo/spine_camera.dart';
import 'package:book_shelved/features/spine_photo/spine_imaging.dart';
import 'package:book_shelved/features/spine_photo/spine_quad.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

enum CaptureStage {
  opening,
  live,
  denied,
  unavailable,
  working,
  result,
  adjusting,
  saved,
}

class SpineCaptureState extends Equatable {
  const new({
    this.stage = CaptureStage.opening,
    this.failed = false,
    this.photo,
    this.area = Rect.zero,
    this.quad,
    this.found = true,
    this.cropped,
    this.savedAs,
  });

  final CaptureStage stage;
  final bool failed;
  final ui.Image? photo;
  final Rect area;
  final SpineQuad? quad;
  final bool found;
  final ui.Image? cropped;
  final String? savedAs;

  SpineCaptureState copyWith({
    CaptureStage? stage,
    bool? failed,
    SpineQuad? quad,
    ui.Image? cropped,
    String? savedAs,
  }) => SpineCaptureState(
    stage: stage ?? this.stage,
    failed: failed ?? this.failed,
    photo: photo,
    area: area,
    quad: quad ?? this.quad,
    found: found,
    cropped: cropped ?? this.cropped,
    savedAs: savedAs ?? this.savedAs,
  );

  @override
  List<Object?> get props => [
    stage,
    failed,
    photo,
    area,
    quad,
    found,
    cropped,
    savedAs,
  ];
}

class SpineCaptureCubit extends Cubit<SpineCaptureState> {
  new({required this._camera, required this._store})
    : super(const SpineCaptureState());

  final SpineCamera _camera;
  final SpinePhotoStore _store;
  bool _paused = false;

  Widget preview(BuildContext context) => _camera.preview(context);

  Future<void> open({bool failed = false}) async {
    emit(SpineCaptureState(failed: failed));
    try {
      await _camera.open();
      if (isClosed) return await _camera.close();
      emit(SpineCaptureState(stage: CaptureStage.live, failed: failed));
    } on SpineCameraDenied {
      _stop(CaptureStage.denied);
    } on Exception {
      _stop(CaptureStage.unavailable);
    }
  }

  void _stop(CaptureStage stage) {
    if (!isClosed) emit(SpineCaptureState(stage: stage));
  }

  Future<void> pause() async {
    if (state.stage != CaptureStage.live) return;
    _paused = true;
    emit(const SpineCaptureState());
    await _camera.close();
  }

  Future<void> resume() async {
    if (!_paused) return;
    _paused = false;
    await open();
  }

  Future<void> shoot({required Rect guide, required Size view}) async {
    if (state.stage != CaptureStage.live) return;
    emit(state.copyWith(stage: CaptureStage.working, failed: false));
    try {
      final photo = await SpineImaging.decode(await _camera.shoot());
      final size = SpineImaging.sizeOf(photo);
      final framed = SpineImaging.onPhoto(guide, view: view, photo: size);
      final found = await SpineImaging.find(photo, framed);
      final quad = found ?? SpineQuad.rect(framed);
      final cropped = found == null
          ? null
          : await SpineImaging.straighten(photo, quad);
      await _camera.close();
      if (isClosed) return;
      emit(
        SpineCaptureState(
          stage: found == null ? CaptureStage.adjusting : CaptureStage.result,
          photo: photo,
          area: SpineImaging.around(framed, size),
          quad: quad,
          found: found != null,
          cropped: cropped,
        ),
      );
    } on Exception {
      if (!isClosed) await open(failed: true);
    }
  }

  void adjust() => emit(state.copyWith(stage: CaptureStage.adjusting));

  void moveCorner(int index, Offset delta) {
    final quad = state.quad;
    if (quad == null) return;
    final area = state.area;
    final corner = quad.corners[index] + delta;
    final moved = quad.withCorner(
      index,
      Offset(
        corner.dx.clamp(area.left, area.right),
        corner.dy.clamp(area.top, area.bottom),
      ),
    );
    if (moved.convex) emit(state.copyWith(quad: moved));
  }

  Future<void> crop() async {
    final SpineCaptureState(:photo, :quad) = state;
    if (photo == null || quad == null) return;
    final cropped = await SpineImaging.straighten(photo, quad);
    if (isClosed) return;
    emit(state.copyWith(stage: CaptureStage.result, cropped: cropped));
  }

  Future<void> use() async {
    final cropped = state.cropped;
    if (cropped == null || state.stage != CaptureStage.result) return;
    emit(state.copyWith(stage: CaptureStage.working, failed: false));
    try {
      final name = await _store.save(await SpineImaging.png(cropped));
      if (isClosed) return;
      emit(state.copyWith(stage: CaptureStage.saved, savedAs: name));
    } on Exception {
      if (isClosed) return;
      emit(state.copyWith(stage: CaptureStage.result, failed: true));
    }
  }

  @override
  Future<void> close() async {
    await super.close();
    await _camera.close();
  }
}
