import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showMorePilesDialog(BuildContext context) async {
  final seeLifetime = await showDialog<bool>(
    context: context,
    builder: (context) => const MorePilesDialog(),
  );
  if ((seeLifetime ?? false) && context.mounted) {
    await context.push<void>('/paywall');
  }
}

class MorePilesDialog extends StatelessWidget {
  const new({super.key});

  static const seeLifetimeKey = Key('more-piles-see-lifetime');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    return AlertDialog(
      title: Text(l10n.morePilesTitle),
      content: Text(
        l10n.morePilesBody(l10n.pileMainName, l10n.pileWishlistName),
      ),
      actionsPadding: EdgeInsets.all(spacing.lg),
      actions: [
        Row(
          spacing: spacing.sm,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.lifetimeNotNow),
              ),
            ),
            Expanded(
              child: FilledButton(
                key: seeLifetimeKey,
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.lifetimeSee),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
