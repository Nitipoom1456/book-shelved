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
import 'package:book_shelved/features/add_book/widgets/purchase_fields.dart';
import 'package:book_shelved/features/add_book/widgets/save_button.dart';
import 'package:book_shelved/features/add_book/widgets/size_and_spine.dart';
import 'package:book_shelved/features/add_book/widgets/step_header.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

enum _CoverAction { camera, gallery, remove }

class ManualStep extends StatelessWidget {
  const new({super.key});

  static const titleKey = Key('add-book-title');
  static const authorKey = Key('add-book-author');
  static const pagesKey = Key('add-book-pages');
  static const isbnKey = Key('add-book-isbn');
  static const coverKey = Key('add-book-cover');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final cubit = context.read<AddBookCubit>();
    final initial = cubit.state.draft;
    final showTitleError = context.select<AddBookCubit, bool>(
      (c) => c.state.showTitleError,
    );
    final notFoundIsbn = context.select<AddBookCubit, String?>(
      (c) => c.state.notFoundIsbn,
    );
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        StepHeader(title: l10n.addBookManualEntry, onBack: cubit.backToSearch),
        if (notFoundIsbn != null)
          Padding(
            padding: EdgeInsets.only(bottom: spacing.lg),
            child: Text(
              l10n.addBookNotFound(notFoundIsbn),
              style: type.bodySecondary.copyWith(color: colors.textSecondary),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: spacing.lg,
          children: [
            const _CoverPicker(),
            Expanded(
              child: Column(
                spacing: spacing.md,
                children: [
                  TextFormField(
                    key: titleKey,
                    initialValue: initial.title,
                    autofocus: initial.title.isEmpty,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.addBookFieldTitle,
                      errorText: showTitleError
                          ? l10n.addBookFieldTitleRequired
                          : null,
                    ),
                    onChanged: cubit.titleChanged,
                  ),
                  TextFormField(
                    key: authorKey,
                    initialValue: initial.authors.join(', '),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.addBookFieldAuthor,
                      hintText: l10n.addBookFieldAuthorHint,
                    ),
                    onChanged: cubit.authorsChanged,
                  ),
                ],
              ),
            ),
          ],
        ),
        const _CoverAccessDenied(),
        SizedBox(height: spacing.md),
        Row(
          spacing: spacing.md,
          children: [
            Expanded(
              child: TextFormField(
                key: pagesKey,
                initialValue: initial.pageCount?.toString() ?? '',
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                decoration: InputDecoration(labelText: l10n.addBookFieldPages),
                onChanged: cubit.pageCountChanged,
              ),
            ),
            Expanded(
              flex: 2,
              child: TextFormField(
                key: isbnKey,
                initialValue: initial.isbn ?? '',
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9Xx -]')),
                  LengthLimitingTextInputFormatter(17),
                ],
                decoration: InputDecoration(labelText: l10n.addBookFieldIsbn),
                onChanged: cubit.isbnChanged,
              ),
            ),
          ],
        ),
        SizedBox(height: spacing.xl),
        const AddBookPurchase(),
        SizedBox(height: spacing.xl),
        const AddBookSizeAndSpine(),
        SizedBox(height: spacing.xl),
        const SaveButton(),
      ],
    );
  }
}

class _CoverPicker extends StatelessWidget {
  const new();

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
            button: true,
            label: l10n.addBookCoverAdd,
            child: Material(
              color: colors.bgSurface,
              borderRadius: radius,
              child: InkWell(
                key: ManualStep.coverKey,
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

class _CoverAccessDenied extends StatelessWidget {
  const new();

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
