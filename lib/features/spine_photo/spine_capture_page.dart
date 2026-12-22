import 'dart:math' as math;

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/platform/system_bars.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/spine_photo/spine_camera.dart';
import 'package:book_shelved/features/spine_photo/spine_capture_cubit.dart';
import 'package:book_shelved/features/spine_photo/widgets/corner_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SpineCapturePage extends StatelessWidget {
  const new({this.camera = PluginSpineCamera.new, super.key});

  static const shutterKey = Key('spine-shutter');

  final SpineCamera Function() camera;

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.paper.data(Brightness.dark),
    child: BlocProvider(
      create: (context) =>
          SpineCaptureCubit(camera: camera(), store: context.read())
            ..open().ignore(),
      child: const _Capture(),
    ),
  );
}

class _Capture extends StatefulWidget {
  const new();

  @override
  State<_Capture> createState() => _CaptureState();
}

class _CaptureState extends State<_Capture> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<SpineCaptureCubit>();
    _lifecycle = AppLifecycleListener(
      onInactive: () => cubit.pause().ignore(),
      onResume: () => cubit.resume().ignore(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemBars.onCanvas(context),
    child: Scaffold(
      backgroundColor: AppColors.of(context).bgCanvas,
      body: BlocConsumer<SpineCaptureCubit, SpineCaptureState>(
        listenWhen: (before, after) => before.stage != after.stage,
        listener: (context, state) {
          switch (state.stage) {
            case CaptureStage.saved:
              Navigator.of(context).pop(state.savedAs);
            case CaptureStage.result:
              Haptics.of(context).light().ignore();
            case _:
          }
        },
        builder: (context, state) => switch (state.stage) {
          CaptureStage.opening ||
          CaptureStage.live => _Viewfinder(state: state),
          CaptureStage.denied || CaptureStage.unavailable => _NoCamera(
            denied: state.stage == CaptureStage.denied,
          ),
          CaptureStage.adjusting => CornerEditor(state: state),
          CaptureStage.result => _Result(state: state),
          CaptureStage.working || CaptureStage.saved => Center(
            child: CircularProgressIndicator.adaptive(
              semanticsLabel: context.l10n.spineWorking,
            ),
          ),
        },
      ),
    ),
  );
}

class _Viewfinder extends StatelessWidget {
  const new({required this.state});

  final SpineCaptureState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final typography = AppTypography.of(context);
    final cubit = context.read<SpineCaptureCubit>();
    final live = state.stage == CaptureStage.live;
    final safe = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final view = constraints.biggest;
        final top = safe.top + AppSizes.glassIconButton + spacing.xl;
        final controls =
            safe.bottom + AppSizes.spineShutter + spacing.xl * 2 + spacing.xxl;
        final height = math.min(
          AppSizes.spineGuideHeight,
          math.max(AppSizes.spineShutter, view.height - top - controls),
        );
        final guide = Rect.fromCenter(
          center: Offset(
            view.width / 2,
            top + (view.height - top - controls) / 2,
          ),
          width: height * AppSizes.spineGuideAspect,
          height: height,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            if (live)
              cubit.preview(context)
            else
              Center(
                child: CircularProgressIndicator.adaptive(
                  semanticsLabel: l10n.spineOpening,
                ),
              ),
            CustomPaint(
              painter: _GuidePainter(
                guide: guide,
                radius: AppRadii.of(context).md,
                scrim: colors.bgScrim,
                frame: colors.textPrimary,
              ),
            ),
            Positioned(
              top: guide.bottom + spacing.md,
              left: spacing.screenMargin,
              right: spacing.screenMargin,
              child: Text(
                state.failed ? l10n.spineFailed : l10n.spineGuide,
                textAlign: TextAlign.center,
                style: typography.body.copyWith(color: colors.textPrimary),
              ),
            ),
            Positioned(
              top: safe.top + spacing.xs,
              left: spacing.xs,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: Navigator.of(context).pop,
                icon: const Icon(Icons.close),
              ),
            ),
            Positioned(
              top: safe.top + spacing.xs,
              right: spacing.xs,
              child: TextButton(
                onPressed: Navigator.of(context).pop,
                child: Text(l10n.spineSkip),
              ),
            ),
            Positioned(
              bottom: safe.bottom + spacing.xl,
              left: 0,
              right: 0,
              child: Center(
                child: _Shutter(
                  onTap: live
                      ? () => cubit.shoot(guide: guide, view: view).ignore()
                      : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Shutter extends StatelessWidget {
  const new({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: context.l10n.spineShoot,
      child: SizedBox.square(
        key: SpineCapturePage.shutterKey,
        dimension: AppSizes.spineShutter,
        child: Material(
          color: colors.textPrimary,
          shape: CircleBorder(
            side: BorderSide(
              color: colors.bgScrim,
              width: AppSpacing.of(context).xs,
            ),
          ),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap),
        ),
      ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  const new({
    required this.guide,
    required this.radius,
    required this.scrim,
    required this.frame,
  });

  final Rect guide;
  final double radius;
  final Color scrim;
  final Color frame;

  @override
  void paint(Canvas canvas, Size size) {
    final window = RRect.fromRectAndRadius(guide, Radius.circular(radius));
    canvas
      ..drawDRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.zero),
        window,
        Paint()..color = scrim,
      )
      ..drawRRect(
        window,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.selectedRing
          ..color = frame,
      );
  }

  @override
  bool shouldRepaint(_GuidePainter oldDelegate) =>
      guide != oldDelegate.guide ||
      radius != oldDelegate.radius ||
      scrim != oldDelegate.scrim ||
      frame != oldDelegate.frame;
}

class _NoCamera extends StatelessWidget {
  const new({required this.denied});

  final bool denied;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.xl),
          child: Column(
            spacing: spacing.lg,
            children: [
              Icon(Icons.no_photography_outlined, color: colors.textSecondary),
              Text(
                denied ? l10n.spineCameraDenied : l10n.addBookScanUnavailable,
                textAlign: TextAlign.center,
                style: AppTypography.of(context).body
                    .copyWith(color: colors.textPrimary),
              ),
              FilledButton(
                onPressed: Navigator.of(context).pop,
                child: Text(l10n.spineSkip),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const new({required this.state});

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
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.spineResultWidth,
                    maxHeight: AppSizes.spineResultHeight,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppRadii.of(context).xs,
                    ),
                    child: RawImage(image: state.cropped),
                  ),
                ),
              ),
            ),
            Semantics(
              header: true,
              child: Text(
                l10n.spineResultTitle,
                textAlign: TextAlign.center,
                style: typography.displayTitle.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            Text(
              state.failed ? l10n.spineFailed : l10n.spineResultBody,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(color: colors.textSecondary),
            ),
            FilledButton(
              onPressed: () => cubit.use().ignore(),
              child: Text(l10n.spineUse),
            ),
            Row(
              spacing: spacing.sm,
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => cubit.open().ignore(),
                    child: Text(l10n.spineRetake),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: cubit.adjust,
                    child: Text(l10n.spineAdjust),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
