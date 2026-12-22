import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:book_shelved/features/add_book/widgets/cover_picker.dart';
import 'package:book_shelved/features/add_book/widgets/purchase_fields.dart';
import 'package:book_shelved/features/add_book/widgets/save_button.dart';
import 'package:book_shelved/features/add_book/widgets/size_and_spine.dart';
import 'package:book_shelved/features/add_book/widgets/step_header.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ManualStep extends StatelessWidget {
  const new({super.key});

  static const titleKey = Key('add-book-title');
  static const authorKey = Key('add-book-author');
  static const pagesKey = Key('add-book-pages');
  static const isbnKey = Key('add-book-isbn');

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
            const CoverPicker(),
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
        const CoverAccessDenied(),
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
