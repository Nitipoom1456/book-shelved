import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SaveButton extends StatelessWidget {
  const new({super.key});

  static const buttonKey = Key('add-book-save');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final status = context.select<AddBookCubit, SaveStatus>(
      (c) => c.state.saveStatus,
    );
    final saving = status == SaveStatus.saving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.of(context).sm,
      children: [
        if (status == SaveStatus.failed)
          Text(
            l10n.addBookSaveFailed,
            textAlign: TextAlign.center,
            style: AppTypography.of(context).bodySecondary
                .copyWith(color: colors.stateDanger),
          ),
        FilledButton(
          key: buttonKey,
          onPressed: saving ? null : context.read<AddBookCubit>().save,
          child: saving
              ? SizedBox.square(
                  dimension: AppSizes.inlineSpinner,
                  child: CircularProgressIndicator(
                    strokeWidth: AppSizes.inlineSpinnerStroke,
                    color: colors.textOnAccent,
                  ),
                )
              : Text(l10n.addBookSave),
        ),
      ],
    );
  }
}
