import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/platform/platform_pickers.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

enum _CoverAction { camera, gallery, remove }

class CoverPicker extends StatelessWidget {
  const new({super.key});

  static const buttonKey = Key('add-book-cover');
  static const double _width = AppSizes.coverMedium;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final cubit = context.read<AddBookCubit>();
    final coverPath = context.select<AddBookCubit, String?>(
      (c) => c.state.draft.coverPath,
    );
    final radius = BorderRadius.circular(AppRadii.of(context).sm);
    return SizedBox(
      width: _width,
      child: Column(
        spacing: AppSpacing.of(context).xs,
        children: [
          Semantics(
            container: true,
            button: true,
            label: l10n.addBookCoverAdd,
            child: Material(
              color: colors.bgSurface,
              borderRadius: radius,
              child: InkWell(
                key: buttonKey,
                borderRadius: radius,
                onTap: () async {
                  final action = await showAppActionSheet<_CoverAction>(
                    context,
                    actions: [
                      AppSheetAction(
                        label: l10n.addBookCoverCamera,
                        value: _CoverAction.camera,
                      ),
                      AppSheetAction(
                        label: l10n.addBookCoverGallery,
                        value: _CoverAction.gallery,
                      ),
                      if (coverPath != null)
                        AppSheetAction(
                          label: l10n.addBookCoverRemove,
                          value: _CoverAction.remove,
                        ),
                    ],
                  );
                  switch (action) {
                    case _CoverAction.camera:
                      await cubit.pickCover(CoverPhotoSource.camera);
                    case _CoverAction.gallery:
                      await cubit.pickCover(CoverPhotoSource.gallery);
                    case _CoverAction.remove:
                      cubit.removeCover();
                    case null:
                      break;
                  }
                },
                child: coverPath == null
                    ? SizedBox(
                        width: _width,
                        height: _width / CoverThumbnail.aspectRatio,
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          color: colors.textSecondary,
                        ),
                      )
                    : CoverThumbnail(
                        seed: coverPath,
                        coverPath: coverPath,
                        width: _width,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CoverAccessDenied extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final denied = context.select<AddBookCubit, CoverPhotoSource?>(
      (c) => c.state.coverAccessDenied,
    );
    if (denied == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: AppSpacing.of(context).sm),
      child: Text(
        switch (denied) {
          CoverPhotoSource.camera => l10n.addBookCameraDenied,
          CoverPhotoSource.gallery => l10n.addBookPhotosDenied,
        },
        style: AppTypography.of(context).bodySecondary
            .copyWith(color: AppColors.of(context).stateDanger),
      ),
    );
  }
}
