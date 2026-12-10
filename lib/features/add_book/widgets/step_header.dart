import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class StepHeader extends StatelessWidget {
  const new({required this.title, super.key, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: spacing.lg),
      child: Row(
        children: [
          if (onBack case final onBack?) ...[
            IconButton(
              onPressed: onBack,
              tooltip: context.l10n.addBookBack,
              icon: const BackButtonIcon(),
            ),
            SizedBox(width: spacing.xs),
          ],
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: AppTypography.of(context).bookTitle
                    .copyWith(color: AppColors.of(context).textPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
