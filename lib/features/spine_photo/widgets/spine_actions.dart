import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SpineActions extends StatelessWidget {
  const new({required this.photo, required this.onChanged, super.key});

  final String? photo;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Future<void> shoot() async {
      FocusManager.instance.primaryFocus?.unfocus();
      final taken = await context.push<String>('/spine');
      if (taken != null) onChanged(taken);
    }

    return Wrap(
      spacing: AppSpacing.of(context).sm,
      children: [
        OutlinedButton(
          onPressed: shoot,
          child: Text(photo == null ? l10n.spineTake : l10n.spineRetake),
        ),
        if (photo != null)
          TextButton(
            onPressed: () => onChanged(null),
            child: Text(l10n.spineRemove),
          ),
      ],
    );
  }
}
