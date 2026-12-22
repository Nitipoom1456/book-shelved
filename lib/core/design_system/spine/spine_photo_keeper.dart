import 'package:book_shelved/core/data/spine/spine_photo_store.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SpinePhotoKeeper extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<SpinePhotoKeeper> createState() => _SpinePhotoKeeperState();
}

class _SpinePhotoKeeperState extends State<SpinePhotoKeeper> {
  late final _photos = SpinePhotos.reading(
    context.read<SpinePhotoStore>().read,
  );

  @override
  void dispose() {
    _photos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SpinePhotoScope(photos: _photos, child: widget.child);
}
