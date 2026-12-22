import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/explore/explore_labels.dart';
import 'package:material_ui/material_ui.dart';

class ExploreActions extends StatelessWidget {
  const new({required this.onSwipe, this.axis = Axis.horizontal, super.key});

  static Key keyOf(SwipeDirection direction) =>
      Key('explore-${direction.name}');

  final ValueChanged<SwipeDirection> onSwipe;
  final Axis axis;

  @override
  Widget build(BuildContext context) => Flex(
    direction: axis,
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    crossAxisAlignment: axis == Axis.horizontal
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.center,
    children: [
      for (final direction in const [
        SwipeDirection.skip,
        SwipeDirection.have,
        SwipeDirection.want,
      ])
        Flexible(
          child: _RoundAction(
            key: keyOf(direction),
            direction: direction,
            labelled: axis == Axis.horizontal,
            onTap: () => onSwipe(direction),
          ),
        ),
    ],
  );
}

class _RoundAction extends StatelessWidget {
  const new({
    required this.direction,
    required this.labelled,
    required this.onTap,
    super.key,
  });

  final SwipeDirection direction;
  final bool labelled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final main = direction == SwipeDirection.want;
    final label = direction.label(context.l10n);
    final (size, icon) = switch (direction) {
      SwipeDirection.skip => (AppSizes.exploreSkipButton, Icons.close),
      SwipeDirection.have => (AppSizes.exploreHaveButton, Icons.arrow_upward),
      SwipeDirection.want => (
        AppSizes.exploreWantButton,
        Icons.favorite_border,
      ),
    };
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.of(context).sm,
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(
              shape: const CircleBorder(),
              shadows: AppElevation.of(context).mid,
            ),
            child: Material(
              color: main ? colors.accentPrimary : colors.bgSurface,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox.square(
                  dimension: size,
                  child: Icon(
                    icon,
                    color: main ? colors.textOnAccent : colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          if (labelled)
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.of(context).labelMedium
                  .copyWith(color: colors.textPrimary),
            ),
        ],
      ),
    );
  }
}
