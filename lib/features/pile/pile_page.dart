import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/themes/theme_backdrop.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/drag/drag_layer.dart';
import 'package:book_shelved/features/pile/flight/pile_flight.dart';
import 'package:book_shelved/features/pile/flight/pile_flight_layer.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/scatter/scatter_view.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/pile_action_bar.dart';
import 'package:book_shelved/features/pile/widgets/pile_add_button.dart';
import 'package:book_shelved/features/pile/widgets/pile_header.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/pile/widgets/season_theme_card.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:book_shelved/features/splash/splash_overlay.dart';
import 'package:book_shelved/features/splash/splash_painter.dart';
import 'package:book_shelved/features/splash/splash_reveal.dart';
import 'package:book_shelved/features/splash/splash_scope.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PilePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PileCubit(
        books: context.read(),
        piles: context.read(),
        spineColors: context.read(),
      ),
      child: const _PileScreen(),
    );
  }
}

class _PileScreen extends StatefulWidget {
  const new();

  @override
  State<_PileScreen> createState() => _PileScreenState();
}

class _PileScreenState extends State<_PileScreen>
    with TickerProviderStateMixin {
  late final _drag = DeskDrag(vsync: this, pile: context.read());
  late final _flight = PileFlight(vsync: this);
  OverlayEntry? _layer;
  SplashCubit? _splash;
  SplashReveal? _reveal;
  bool _readied = false;

  @override
  void initState() {
    super.initState();
    _drag.hidden.addListener(_toggleLayer);
    final splash = SplashScope.maybeOf(context);
    if (splash != null && splash.state != SplashStage.done) {
      _splash = splash;
      _reveal = SplashReveal(vsync: this);
    }
  }

  static bool _loaded(PileState state) => switch (state.status) {
    PileStatus.loading => false,
    PileStatus.failure => true,
    PileStatus.ready => state.deskLoaded,
  };

  Future<void> _precacheThenReady(PileState state) async {
    final splash = _splash;
    if (splash == null || _readied) return;
    _readied = true;
    final covers = context.read<CoverCache>();
    bool kept(Book book) => switch ((book.coverPath, book.coverUrl)) {
      (_?, _) => true,
      (_, final url?) => covers.isKept(url),
      _ => false,
    };
    final onDevice = <Future<void>>[];
    for (final book in state.desk) {
      final loading = CoverThumbnail.precache(
        context,
        width: AppSizes.deskCover,
        coverUrl: book.coverUrl,
        coverPath: book.coverPath,
      );
      if (kept(book)) {
        onDevice.add(loading);
      } else {
        loading.ignore();
      }
    }
    await Future.wait(onDevice);
    splash.ready();
  }

  List<SplashTarget>? _splashTargets(RenderBox overlay) {
    final state = context.read<PileCubit>().state;
    if (state.status != PileStatus.ready || state.scattered) return null;
    if (state.pile.isEmpty) return const [];
    final poses = _flight.report?.call();
    final pile = _drag.pileKey.currentContext?.findRenderObject();
    if (poses == null || pile is! RenderBox || !pile.hasSize) return null;
    final baseLength = SpineMetrics.baseLengthFor(
      MediaQuery.sizeOf(context).width,
    );
    final screen = Offset.zero & overlay.size;
    final targets = <SplashTarget>[];
    for (final book in state.pile.take(BrandMark.bookCount)) {
      final pose = poses[book.id];
      if (pose == null) break;
      final center = overlay.globalToLocal(pile.localToGlobal(pose.center));
      if (!screen.contains(center)) break;
      targets.add(
        SplashTarget(
          center: center,
          size: SpineMetrics.size(book, baseLength: baseLength),
          angle: pose.angle,
          spine: BookSpine.painterFor(context, book, age: state.ageOf(book)),
        ),
      );
    }
    return targets;
  }

  void _toggleLayer() {
    if (_drag.hidden.value == null) {
      _removeLayer();
    } else if (_layer == null) {
      final layer = OverlayEntry(builder: (_) => DragLayer(drag: _drag));
      Overlay.of(context).insert(layer);
      _layer = layer;
    }
  }

  void _removeLayer() {
    _layer
      ?..remove()
      ..dispose();
    _layer = null;
  }

  @override
  void dispose() {
    _removeLayer();
    _drag.dispose();
    _flight.dispose();
    _reveal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final margin = EdgeInsets.symmetric(horizontal: spacing.screenMargin);
    final body = SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: margin.copyWith(top: spacing.lg, bottom: spacing.lg),
            child: const SplashChrome(child: PileHeader()),
          ),
          Padding(
            padding: margin,
            child: const SplashChrome(child: SeasonThemeCard()),
          ),
          Padding(
            padding: margin,
            child: const SplashChrome(child: Desk()),
          ),
          Expanded(
            child: KeyedSubtree(key: _drag.pileKey, child: const _PileBody()),
          ),
        ],
      ),
    );
    Widget scaffold(Color background) => Scaffold(
      backgroundColor: background,
      floatingActionButton: const SplashChrome(child: PileAddButton()),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: body,
    );
    final reveal = _reveal;
    final splash = _splash;
    final page = DeskDragScope(
      drag: _drag,
      child: PileFlightScope(
        flight: _flight,
        child: Stack(
          children: [
            const Positioned.fill(child: ThemeBackdrop()),
            if (reveal == null)
              scaffold(Colors.transparent)
            else
              ListenableBuilder(
                listenable: reveal,
                builder: (context, _) => scaffold(
                  AppColors.of(context).brandCi
                      .withValues(alpha: 1 - reveal.background),
                ),
              ),
          ],
        ),
      ),
    );
    if (reveal == null || splash == null) return page;
    return BlocListener<PileCubit, PileState>(
      listenWhen: (_, state) => !_readied && _loaded(state),
      listener: (_, state) => _precacheThenReady(state).ignore(),
      child: Stack(
        children: [
          SplashRevealScope(reveal: reveal, child: page),
          Positioned.fill(
            child: SplashOverlay(
              splash: splash,
              reveal: reveal,
              targets: _splashTargets,
            ),
          ),
        ],
      ),
    );
  }
}

class _PileBody extends StatelessWidget {
  const new();

  static const ValueKey<String> _scatterKey = ValueKey('scatter');

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PileCubit>().state;
    final spacing = AppSpacing.of(context);
    return switch (state.status) {
      PileStatus.loading => const SizedBox.shrink(),
      PileStatus.failure => _Message(title: context.l10n.pileLoadFailed),
      PileStatus.ready when state.pile.isEmpty => _Message(
        title: context.l10n.pileEmptyTitle,
        body: context.l10n.pileEmptyBody,
      ),
      PileStatus.ready => Stack(
        fit: StackFit.expand,
        children: [
          _Arrangement(state: state),
          if (PileFlightScope.maybeOf(context) case final flight?)
            PileFlightLayer(
              flight: flight,
              books: state.pile,
              ageOf: state.ageOf,
            ),
          Positioned(
            top: spacing.sm,
            left: spacing.screenMargin,
            right: spacing.screenMargin,
            child: SplashChrome(child: _Actions(state: state)),
          ),
        ],
      ),
    };
  }
}

class _Arrangement extends StatelessWidget {
  const new({required this.state});

  final PileState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PileCubit>();
    final spacing = AppSpacing.of(context);
    final reduced = AppMotion.reduceMotion(context);
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + spacing.xxxl + spacing.xxl;
    void gather(String id) => _arrange(context, () => cubit.gather(id));
    return AnimatedSwitcher(
      duration: reduced ? AppMotion.arrangeReduced : Duration.zero,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: state.fullyScattered
          ? ScatterView(
              key: _PileBody._scatterKey,
              books: state.pile,
              positions: state.scatter,
              bottomInset: bottomInset,
              start: state.smashFrom,
              ageOf: state.ageOf,
              landing: state.landing,
              onLandingStarted: cubit.landingStarted,
              onSettled: (positions) => cubit.scattered(positions).ignore(),
              rearranging: state.rearranging,
              onGather: gather,
            )
          : PileView(
              key: ValueKey('stack/${state.arrangement}'),
              books: state.scatter.isEmpty ? state.pile : state.stack,
              bottomInset: bottomInset,
              topInset: AppSizes.pileActionBarHeight + spacing.sm,
              ageOf: state.ageOf,
              daysOf: state.daysOf,
              landing: state.landing,
              onLandingStarted: cubit.landingStarted,
              smashing: state.smashRequested,
              onSmash: cubit.smashFrom,
              floor: state.floor,
              floorPositions: state.scatter,
              rearranging: state.rearranging,
              onMoved: cubit.moveInStack,
              onGather: gather,
            ),
    );
  }
}

void _arrange(BuildContext context, VoidCallback change) {
  final flight = PileFlightScope.maybeOf(context);
  if (flight == null || AppMotion.reduceMotion(context)) return change();
  flight.run(change);
}

class _Actions extends StatelessWidget {
  const new({required this.state});

  final PileState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PileCubit>();
    final l10n = context.l10n;
    if (state.rearranging) {
      return PileRearrangeBar(
        hint: state.floor.isEmpty
            ? l10n.pileRearrangeHint
            : l10n.pileGatherHint,
        onDone: () => cubit.doneRearranging().ignore(),
      );
    }
    final canArrange = state.canArrange;
    return PileActionBar(
      onSmash: state.canSmash ? cubit.smash : null,
      onDefaultOrder: canArrange
          ? () => _arrange(context, () => cubit.defaultOrder().ignore())
          : null,
      onShuffle: canArrange
          ? () => _arrange(context, () => cubit.shuffle().ignore())
          : null,
      onRearrange: canArrange ? cubit.startRearranging : null,
    );
  }
}

class _Message extends StatelessWidget {
  const new({required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    return SplashChrome(
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: spacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: spacing.sm,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: typography.bookTitle.copyWith(color: colors.textPrimary),
              ),
              if (body case final body?)
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: typography.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
