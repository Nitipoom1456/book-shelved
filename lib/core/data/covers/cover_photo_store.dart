enum CoverPhotoSource { camera, gallery }

abstract interface class CoverPhotoStore {
  Future<String?> pick(CoverPhotoSource source);
}

class CoverPhotoAccessDenied implements Exception {
  const new(this.source);

  final CoverPhotoSource source;

  @override
  String toString() => 'CoverPhotoAccessDenied: ${source.name}';
}
