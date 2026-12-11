import 'package:book_shelved/core/design_system/platform/system_bars.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:book_shelved/features/splash/splash_painter.dart';
import 'package:book_shelved/features/splash/splash_reveal.dart';
import 'package:book_shelved/features/splash/splash_timeline.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

typedef SplashTargets = List<SplashTarget>? Function(RenderBox overlay);

class SplashOverlay extends StatefulWidget {
  const new({
    required this.splash,
    required this.reveal,
    required this.targets,
    super.key,
  });

  final SplashCubit splash;
  final SplashReveal reveal;
  final SplashTargets targets;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> {
  List<SplashTarget> _targets = const [];

  @override
  void initState() {
    super.initState();
    widget.reveal.addListener(_revealed);
    if (widget.splash.state == SplashStage.leaving) _leaveAfterFrame();
  }

  bool get _onBrand {
    final reveal = widget.reveal;
    if (!reveal.started) return true;
    return reveal.timeline.grows
        ? reveal.background < 0.5
        : reveal.timeline.cover(reveal.elapsed) >= 0.5;
  }

  void _revealed() {
    if (widget.reveal.done) widget.splash.left();
  }

  void _leaveAfterFrame() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _leave())
      ..scheduleFrame();
  }

  void _leave() {
    if (!mounted || widget.reveal.started) return;
    final box = context.findRenderObject();
    final targets = AppMotion.reduceMotion(context) || box is! RenderBox
        ? null
        : widget.targets(box);
    setState(() => _targets = targets ?? const []);
    widget.reveal.start(
      targets == null
          ? const SplashTimeline.fade()
          : SplashTimeline.grow(books: targets.length),
    );
  }

  @override
  void dispose() {
    widget.reveal.removeListener(_revealed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return BlocConsumer<SplashCubit, SplashStage>(
      bloc: widget.splash,
      listenWhen: (_, stage) => stage == SplashStage.leaving,
      listener: (_, _) => _leaveAfterFrame(),
      builder: (context, stage) => switch (stage) {
        SplashStage.done => const SizedBox.shrink(),
        _ => ListenableBuilder(
          listenable: widget.reveal,
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: _onBrand
                ? SystemBars.onBrand(context)
                : SystemBars.onCanvas(context),
            child: child!,
          ),
          child: AbsorbPointer(
            child: CustomPaint(
              size: Size.infinite,
              painter: SplashPainter(
                reveal: widget.reveal,
                targets: _targets,
                background: colors.brandCi,
                mark: colors.brandOnCi,
                shadows: AppElevation.of(context).low,
              ),
            ),
          ),
        ),
      },
    );
  }
}
