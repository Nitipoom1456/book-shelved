import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class PileActionBar extends StatelessWidget {
  const new({
    required this.onSmash,
    required this.onDefaultOrder,
    required this.onShuffle,
    required this.onRearrange,
    super.key,
  });

  static const collapsedKey = Key('pile-actions-collapsed');

  final VoidCallback? onSmash;
  final VoidCallback? onDefaultOrder;
  final VoidCallback? onShuffle;
  final VoidCallback? onRearrange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final actions = [
      (icon: Icons.bolt_rounded, label: l10n.pileSmash, onPressed: onSmash),
      (
        icon: Icons.sort_rounded,
        label: l10n.pileDefaultOrder,
        onPressed: onDefaultOrder,
      ),
      (
        icon: Icons.shuffle_rounded,
        label: l10n.pileShuffle,
        onPressed: onShuffle,
      ),
      (
        icon: Icons.swap_vert_rounded,
        label: l10n.pileRearrange,
        onPressed: onRearrange,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <
            actions.length * AppSizes.pileActionMinWidth) {
          return Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _Collapsed(actions: actions),
          );
        }
        return _Bar(
          child: Row(
            children: [
              for (final action in actions)
                Expanded(
                  child: _ActionButton(
                    icon: action.icon,
                    label: action.label,
                    onPressed: action.onPressed,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

typedef _Action = ({IconData icon, String label, VoidCallback? onPressed});

class _Bar extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSizes.pileActionBarHeight,
    child: GlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.of(context).md),
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.of(context).xs),
        child: child,
      ),
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const new({required this.icon, required this.label, this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radii = AppRadii.of(context);
    final spacing = AppSpacing.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: colors.textPrimary,
        disabledForegroundColor: colors.textTertiary,
        padding: EdgeInsets.symmetric(horizontal: spacing.xs),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radii.sm),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            Text(label, style: AppTypography.of(context).labelMedium),
          ],
        ),
      ),
    );
  }
}

class _Collapsed extends StatelessWidget {
  const new({required this.actions});

  final List<_Action> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MenuAnchor(
      menuChildren: [
        for (final action in actions)
          MenuItemButton(
            leadingIcon: Icon(action.icon),
            onPressed: action.onPressed,
            child: Text(action.label),
          ),
      ],
      builder: (context, menu, _) => GlassSurface(
        borderRadius: BorderRadius.circular(AppRadii.of(context).full),
        child: TextButton.icon(
          key: PileActionBar.collapsedKey,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          style: TextButton.styleFrom(foregroundColor: colors.textPrimary),
          icon: const Icon(Icons.tune_rounded),
          label: Text(context.l10n.pileActions),
        ),
      ),
    );
  }
}

class PileRearrangeBar extends StatelessWidget {
  const new({required this.hint, required this.onDone, super.key});

  final String hint;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    return _Bar(
      child: Row(
        children: [
          SizedBox(width: spacing.sm),
          Expanded(
            child: Text(
              hint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.of(context).labelMedium
                  .copyWith(color: colors.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: onDone,
            child: Text(context.l10n.pileRearrangeDone),
          ),
        ],
      ),
    );
  }
}
