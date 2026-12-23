import 'dart:math' as math;

import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:book_shelved/features/reading_goal/reading_goal_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class GoalRing extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReadingGoalCubit?>()?.state;
    final progress = state?.progress;
    final books = state?.now?.books ?? 0;
    if (progress == null && books == 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final reached = progress?.stage == GoalStage.reached;
    final share = progress?.share ?? 0;
    return GlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.of(context).full),
      child: SizedBox.square(
        dimension: AppSizes.glassIconButton,
        child: IconButton(
          padding: EdgeInsets.zero,
          tooltip: switch (progress) {
            null => l10n.goalOpen,
            _ when reached => l10n.goalRingReached,
            _ => l10n.goalRing(
              NumberFormat.percentPattern(
                Localizations.localeOf(context).toLanguageTag(),
              ).format((share * 100).floor() / 100),
            ),
          },
          onPressed: () => context.push('/goal'),
          icon: TweenAnimationBuilder<double>(
            tween: Tween(end: share),
            duration: AppMotion.reduceMotion(context)
                ? Duration.zero
                : AppMotion.goalRing,
            curve: AppMotion.standardCurve,
            builder: (context, share, icon) => CustomPaint(
              size: const Size.square(AppSizes.goalRing),
              painter: _RingPainter(
                share: share,
                color: reached ? colors.accentPickle : colors.textPrimary,
                track: colors.textTertiary,
              ),
              child: SizedBox.square(dimension: AppSizes.goalRing, child: icon),
            ),
            child: Icon(
              reached ? Icons.check_rounded : Icons.flag_outlined,
              size: AppSizes.goalRingIcon,
              color: colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const new({required this.share, required this.color, required this.track});

  final double share;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = (Offset.zero & size).deflate(AppSizes.goalRingStroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hairline
      ..color = track;
    canvas.drawOval(circle, paint);
    if (share <= 0) return;
    canvas.drawArc(
      circle,
      -math.pi / 2,
      2 * math.pi * share,
      false,
      paint
        ..strokeWidth = AppSizes.goalRingStroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.share != share || old.color != color || old.track != track;
}
