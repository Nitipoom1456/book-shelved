import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/spine_photo/spine_capture_cubit.dart';
import 'package:book_shelved/features/spine_photo/spine_quad.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class CornerEditor extends StatelessWidget {
  const new({required this.state, super.key});

  static Key cornerKey(int index) => Key('spine-corner-$index');

  final SpineCaptureState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final cubit = context.read<SpineCaptureCubit>();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(spacing.screenMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing.md,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.spineAdjustTitle,
                textAlign: TextAlign.center,
                style: typography.displayTitle.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            Text(
              state.found ? l10n.spineAdjustBody : l10n.spineNotFound,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(color: colors.textSecondary),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.glassIconButton / 2),
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      _board(context, constraints.biggest),
                ),
              ),
            ),
            FilledButton(
              onPressed: () => cubit.crop().ignore(),
              child: Text(l10n.spineCrop),
            ),
            TextButton(
              onPressed: () => cubit.open().ignore(),
              child: Text(l10n.spineRetake),
            ),
          ],
        ),
      ),
    );
  }

  Widget _board(BuildContext context, Size room) {
    final SpineCaptureState(:photo, :quad, :area) = state;
    if (photo == null || quad == null || area.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final cubit = context.read<SpineCaptureCubit>();
    final scale = math.min(room.width / area.width, room.height / area.height);
    final shown = quad.map((corner) => (corner - area.topLeft) * scale);
    final labels = [
      l10n.spineCornerTopLeft,
      l10n.spineCornerTopRight,
      l10n.spineCornerBottomRight,
      l10n.spineCornerBottomLeft,
    ];
    return Center(
      child: SizedBox.fromSize(
        size: area.size * scale,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _BoardPainter(
                  photo: photo,
                  area: area,
                  quad: shown,
                  scrim: colors.bgScrim,
                  line: colors.accentPickle,
                ),
              ),
            ),
            for (final (index, corner) in shown.corners.indexed)
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: corner,
                  width: AppSizes.glassIconButton,
                  height: AppSizes.glassIconButton,
                ),
                child: Semantics(
                  label: labels[index],
                  child: GestureDetector(
                    key: cornerKey(index),
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (drag) =>
                        cubit.moveCorner(index, drag.delta / scale),
                    child: Center(
                      child: Container(
                        width: AppSizes.spineCornerDot,
                        height: AppSizes.spineCornerDot,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.accentPickle,
                          border: Border.all(
                            color: colors.textPrimary,
                            width: AppSizes.selectedRing,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const new({
    required this.photo,
    required this.area,
    required this.quad,
    required this.scrim,
    required this.line,
  });

  final ui.Image photo;
  final Rect area;
  final SpineQuad quad;
  final Color scrim;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final spine = Path()..addPolygon(quad.corners, true);
    canvas
      ..drawImageRect(
        photo,
        area,
        bounds,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawPath(
        Path.combine(PathOperation.difference, Path()..addRect(bounds), spine),
        Paint()..color = scrim,
      )
      ..drawPath(
        spine,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.selectedRing
          ..color = line,
      );
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) =>
      photo != oldDelegate.photo ||
      area != oldDelegate.area ||
      quad != oldDelegate.quad ||
      scrim != oldDelegate.scrim ||
      line != oldDelegate.line;
}
