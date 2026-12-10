import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:book_shelved/features/add_book/scan/camera_isbn_scanner.dart';
import 'package:book_shelved/features/add_book/widgets/step_header.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ScanStep extends StatelessWidget {
  const new({required this.scanner, super.key});

  final IsbnScannerBuilder scanner;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final cubit = context.read<AddBookCubit>();
    final (lookup, isbn) = context.select<AddBookCubit, (IsbnLookup, String?)>(
      (c) => (c.state.lookup, c.state.scannedIsbn),
    );
    void typeInstead() => cubit.enterManually(isbn: cubit.state.scannedIsbn);
    return ListView(
      children: [
        StepHeader(title: l10n.addBookScanIsbn, onBack: cubit.backToSearch),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.of(context).md),
          child: SizedBox(
            height: AppSizes.cameraPreview,
            child: Stack(
              fit: StackFit.expand,
              children: [
                scanner(cubit.isbnScanned, typeInstead),
                if (lookup == IsbnLookup.lookingUp)
                  ColoredBox(
                    color: colors.bgScrim,
                    child: const Center(
                      child: CircularProgressIndicator.adaptive(),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(height: spacing.lg),
        Text(
          switch ((lookup, isbn)) {
            (IsbnLookup.lookingUp, final isbn?) => l10n.addBookScanLookingUp(
              isbn,
            ),
            (IsbnLookup.failed, final isbn?) => l10n.addBookScanLookupFailed(
              isbn,
            ),
            _ => l10n.addBookScanHint,
          },
          textAlign: TextAlign.center,
          style: type.body.copyWith(
            color: lookup == IsbnLookup.failed
                ? colors.stateDanger
                : colors.textSecondary,
          ),
        ),
        SizedBox(height: spacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: spacing.sm,
          children: [
            if (lookup == IsbnLookup.failed)
              FilledButton(
                onPressed: cubit.retryLookup,
                child: Text(l10n.addBookTryAgain),
              ),
            TextButton(
              onPressed: typeInstead,
              child: Text(l10n.addBookTypeInstead),
            ),
          ],
        ),
      ],
    );
  }
}
