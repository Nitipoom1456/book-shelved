import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:book_shelved/features/spine_photo/widgets/size_chips.dart';
import 'package:book_shelved/features/spine_photo/widgets/spine_actions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AddBookSizeAndSpine extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final cubit = context.read<AddBookCubit>();
    final draft = context.select<AddBookCubit, BookDraft>((c) => c.state.draft);
    final size = draft.size;
    final label = typography.bodySecondary.copyWith(
      color: colors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.md,
      children: [
        Row(
          spacing: spacing.lg,
          children: [
            _SpineThumb(photo: draft.spinePhoto),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: spacing.xs,
                children: [
                  Text(l10n.spineRow, style: label),
                  SpineActions(
                    photo: draft.spinePhoto,
                    onChanged: cubit.spinePhotoChanged,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (size.source == SizeSource.api)
          Text(
            '${sizeSummary(context, size)} · ${l10n.sizeFromGoogle}',
            style: label,
          )
        else ...[
          Text(switch ((size.source, draft.pageCount)) {
            (SizeSource.estimate, final pages?) => l10n.sizeGuessedFrom(pages),
            (SizeSource.estimate, null) => l10n.sizeGuessed,
            _ => l10n.sizeLabel,
          }, style: label),
          SizeChips(size: size, onChanged: cubit.sizeChanged),
        ],
      ],
    );
  }
}

class _SpineThumb extends StatelessWidget {
  const new({required this.photo});

  final String? photo;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final image = SpinePhotoScope.named(context, photo);
    return Semantics(
      image: true,
      label: image == null ? null : context.l10n.spinePhotoLabel,
      child: Container(
        width: AppSizes.spineThumbWidth,
        height: AppSizes.spineThumbHeight,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.of(context).xs),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: image == null
            ? Icon(
                Icons.photo_camera_outlined,
                size: AppSizes.inlineSpinner,
                color: colors.textSecondary,
              )
            : RawImage(image: image, fit: BoxFit.cover),
      ),
    );
  }
}
