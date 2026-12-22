import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:book_shelved/features/add_book/widgets/cover_picker.dart';
import 'package:book_shelved/features/add_book/widgets/purchase_fields.dart';
import 'package:book_shelved/features/add_book/widgets/save_button.dart';
import 'package:book_shelved/features/add_book/widgets/size_and_spine.dart';
import 'package:book_shelved/features/add_book/widgets/step_header.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ConfirmStep extends StatelessWidget {
  const new({super.key});

  static const removeCoverKey = Key('confirm-remove-cover');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final cubit = context.read<AddBookCubit>();
    final draft = context.select<AddBookCubit, BookDraft>(
      (cubit) => cubit.state.draft,
    );
    final coverUrl = draft.coverUrl ?? draft.borrowedCoverUrl;
    final pages = draft.pageCount;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        StepHeader(title: l10n.addBookConfirmTitle, onBack: cubit.backToSearch),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: spacing.lg,
          children: [
            if (coverUrl == null)
              const CoverPicker()
            else
              CoverThumbnail(
                seed: draft.googleBooksId ?? draft.title,
                coverUrl: coverUrl,
                width: AppSizes.coverMedium,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: spacing.xs,
                children: [
                  Text(
                    draft.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: type.bookTitle.copyWith(color: colors.textPrimary),
                  ),
                  if (draft.authors.isNotEmpty)
                    Text(
                      draft.authors.join(', '),
                      style: type.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  if (pages != null)
                    Text(
                      l10n.addBookPages(pages),
                      style: type.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  if (draft.borrowedCoverUrl != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.addBookCoverBorrowed,
                        style: type.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      key: removeCoverKey,
                      onPressed: cubit.removeBorrowedCover,
                      child: Text(l10n.addBookCoverBorrowedRemove),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const CoverAccessDenied(),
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
