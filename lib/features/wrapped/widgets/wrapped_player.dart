import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:book_shelved/core/design_system/covers/cover_image.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/share/image_share.dart';
import 'package:book_shelved/features/wrapped/widgets/wrapped_chrome.dart';
import 'package:book_shelved/features/wrapped/widgets/wrapped_slide_view.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class WrappedPlayer extends StatefulWidget {
  const new({required this.stats, super.key});

  final WrappedStats stats;

  @override
  State<WrappedPlayer> createState() => _WrappedPlayerState();
}

class _WrappedPlayerState extends State<WrappedPlayer>
    with TickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: AppMotion.wrappedSlide,
  )..addStatusListener(_onProgress);
  late final _entrance = AnimationController(vsync: this);
  late final AppLifecycleListener _lifecycle;
  final GlobalKey _shareSlot = GlobalKey();
  final GlobalKey _shareCard = GlobalKey();
  final GlobalKey _shareButton = GlobalKey();

  var _index = 0;
  var _holding = false;
  var _sharing = false;
  var _away = false;
  var _auto = true;
  var _reduced = false;
  var _started = false;
  WrappedSlide? _capturing;

  List<WrappedSlide> get _slides => widget.stats.slides;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = AppMotion.reduceMotion(context);
    _auto = !_reduced && !MediaQuery.accessibleNavigationOf(context);
    _entrance.duration = _reduced
        ? AppMotion.wrappedReduced
        : WrappedEntrance.duration;
    if (!_started) {
      _started = true;
      _entrance.forward();
    }
    _sync();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _progress.dispose();
    _entrance.dispose();
    super.dispose();
  }

  void _onLifecycle(AppLifecycleState state) {
    _away = state != AppLifecycleState.resumed;
    _sync();
  }

  void _onProgress(AnimationStatus status) {
    if (status.isCompleted && _index < _slides.length - 1) _go(_index + 1);
  }

  void _sync() {
    if (_auto && !_holding && !_sharing && !_away) {
      _progress.forward();
    } else {
      _progress.stop();
    }
  }

  void _hold({required bool down}) {
    _holding = down;
    _sync();
  }

  void _go(int index) {
    if (index >= _slides.length) return;
    setState(() => _index = index < 0 ? 0 : index);
    _progress.value = 0;
    _entrance.forward(from: 0);
    _sync();
  }

  void _onDragEnd(DragEndDetails details) {
    if ((details.primaryVelocity ?? 0) > kMinFlingVelocity) {
      closeWrapped(context);
    }
  }

  Future<void> _share() async {
    final slide = _slides[_index];
    final share = context.read<ImageShare>();
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.wrappedShareFailed;
    final origin = switch (_shareButton.currentContext?.findRenderObject()) {
      final RenderBox box => box.localToGlobal(Offset.zero) & box.size,
      _ => null,
    };
    setState(() => _sharing = true);
    _sync();
    try {
      final png = await _capture(slide);
      await share.shareImage(
        png,
        name: 'gong-book-wrapped-${widget.stats.year}-${_index + 1}.png',
        origin: origin,
      );
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) {
        setState(() {
          _sharing = false;
          _capturing = null;
        });
        _sync();
      }
    }
  }

  Future<Uint8List> _capture(WrappedSlide slide) async {
    if (slide case PriciestSlide(:final book)) {
      final slot = _shareSlot.currentContext!;
      final cover = coverImage(
        slot,
        width: AppSizes.wrappedCover,
        coverUrl: book.coverUrl,
        coverPath: book.coverPath,
      );
      if (cover != null) {
        await precacheImage(cover, slot, onError: (_, _) {});
      }
    }
    setState(() => _capturing = slide);
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _shareCard.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(
      pixelRatio: AppSizes.wrappedSharePixelRatio,
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final slide = _slides[_index];
    final (:ground, :ink) = wrappedGround(slide, AppColors.of(context));
    final capturing = _capturing;
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          child: ExcludeSemantics(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                devicePixelRatio: AppSizes.wrappedSharePixelRatio,
                textScaler: TextScaler.noScaling,
              ),
              child: KeyedSubtree(
                key: _shareSlot,
                child: capturing == null
                    ? const SizedBox.shrink()
                    : RepaintBoundary(
                        key: _shareCard,
                        child: WrappedShareCard(
                          slide: capturing,
                          year: widget.stats.year,
                          coverColors: widget.stats.coverColors,
                        ),
                      ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: WrappedBackdrop(
            ground: ground,
            coverColors: widget.stats.coverColors,
          ),
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapDown: (_) => _hold(down: true),
              onTapUp: (details) {
                _hold(down: false);
                _go(
                  details.localPosition.dx < constraints.maxWidth / 3
                      ? _index - 1
                      : _index + 1,
                );
              },
              onTapCancel: () => _hold(down: false),
              onLongPressStart: (_) => _hold(down: true),
              onLongPressEnd: (_) => _hold(down: false),
              onVerticalDragEnd: _onDragEnd,
            ),
          ),
        ),
        Positioned.fill(
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: l10n.wrappedPrevious,
                  onTap: () => _go(_index - 1),
                  child: const SizedBox.expand(),
                ),
              ),
              Expanded(
                flex: 2,
                child: Semantics(
                  button: true,
                  label: l10n.wrappedNext,
                  onTap: () => _go(_index + 1),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.only(top: spacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: spacing.md),
                  child: _ProgressBars(
                    count: _slides.length,
                    index: _index,
                    progress: _auto ? _progress : null,
                    ink: ink,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    spacing.sm,
                    spacing.lg,
                    0,
                  ),
                  child: WrappedHeader(year: widget.stats.year, tint: ground),
                ),
                Expanded(
                  child: IgnorePointer(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        spacing.xl,
                        spacing.xxxl,
                        spacing.xl,
                        spacing.lg,
                      ),
                      child: WrappedEntrance(
                        animation: _entrance,
                        reduced: _reduced,
                        child: WrappedFit(
                          child: KeyedSubtree(
                            key: ValueKey(_index),
                            child: WrappedSlideBody(slide: slide, ink: ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    0,
                    spacing.lg,
                    spacing.lg,
                  ),
                  child: WrappedPillButton(
                    key: _shareButton,
                    label: l10n.wrappedShare,
                    icon: Icons.ios_share,
                    tint: ground,
                    busy: _sharing,
                    onPressed: _share,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressBars extends StatelessWidget {
  const new({
    required this.count,
    required this.index,
    required this.progress,
    required this.ink,
  });

  final int count;
  final int index;
  final Animation<double>? progress;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.of(context).full);
    Widget bar(double filled) => ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: AppSizes.wrappedProgress,
        child: ColoredBox(
          color: ink.withValues(alpha: AppColors.wrappedTrack),
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: filled,
            child: ColoredBox(color: ink),
          ),
        ),
      ),
    );
    final progress = this.progress;
    return ExcludeSemantics(
      child: Row(
        spacing: AppSpacing.of(context).xs,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: i == index && progress != null
                  ? AnimatedBuilder(
                      animation: progress,
                      builder: (context, _) => bar(progress.value),
                    )
                  : bar(i <= index ? 1 : 0),
            ),
        ],
      ),
    );
  }
}
