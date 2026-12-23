import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_decor.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_santa.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_snow_cap.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_tree.dart';
import 'package:book_shelved/core/design_system/themes/theme_backdrop.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/motion/shake.dart';
import 'package:book_shelved/core/motion/tilt.dart';
import 'package:book_shelved/features/desk/desk_cubit.dart';
import 'package:book_shelved/features/explore/widgets/explore_entry.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:book_shelved/features/pile/drag/drag_layer.dart';
import 'package:book_shelved/features/pile/flight/pile_flight.dart';
import 'package:book_shelved/features/pile/flight/pile_flight_layer.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/pile_shake.dart';
import 'package:book_shelved/features/pile/pile_swipe.dart';
import 'package:book_shelved/features/pile/pile_turn.dart';
import 'package:book_shelved/features/pile/scatter/scatter_view.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/overflow_card.dart';
import 'package:book_shelved/features/pile/widgets/pile_action_bar.dart';
import 'package:book_shelved/features/pile/widgets/pile_add_button.dart';
import 'package:book_shelved/features/pile/widgets/pile_header.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/pile/widgets/pull_to_sync.dart';
import 'package:book_shelved/features/pile/widgets/season_theme_card.dart';
import 'package:book_shelved/features/pile/zoom/pile_zoom.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/reading_goal/widgets/goal_ring.dart';
import 'package:book_shelved/features/shelf/shelf_cubit.dart';
import 'package:book_shelved/features/shelf/shelf_flight.dart';
import 'package:book_shelved/features/shelf/widgets/shelf_flight_layer.dart';
import 'package:book_shelved/features/shelf/widgets/shelf_view.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:book_shelved/features/splash/splash_overlay.dart';
import 'package:book_shelved/features/splash/splash_painter.dart';
import 'package:book_shelved/features/splash/splash_reveal.dart';
import 'package:book_shelved/features/splash/splash_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PilePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              PilesCubit(piles: context.read(), entitlements: context.read()),
        ),
        BlocProvider(create: (context) => DeskCubit(books: context.read())),
        BlocProvider(create: (context) => ShelfCubit(books: context.read())),
      ],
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
  late final _drag = DeskDrag(vsync: this, desk: context.read());
  final _pages = PageController();
  late final PileSwipe _swipe = PileSwipe(pages: _pages);
  late final PileTurn _turn = PileTurn(
    vsync: this,
    onViewers: () => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncSensors();
    }),
  );
  late final Tilt _tilt = context.read<Tilt>();
  final _tiltFilter = TiltFilter();
  StreamSubscription<TiltSample>? _tiltSamples;
  StreamSubscription<bool>? _tiltSetting;
  StreamSubscription<String>? _widgetTaps;
  late final Shake _shake = context.read<Shake>();
  final _shakeDetector = ShakeDetector();
  final _pileShake = PileShake();
  StreamSubscription<ShakeSample>? _shakeSamples;
  AppLifecycleListener? _lifecycle;
  bool _tiltAllowed = false;
  bool _shakeAllowed = false;
  late final AnimationController _unzoom = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  )..addListener(_unzooming);
  double _unzoomFrom = 1;
  final _panes = <String, GlobalKey<_PilePaneState>>{};
  final _deskBlock = ValueNotifier<double>(0);
  final _zoom = PileZoom();
  late final _shelf = ShelfFlight(shelve: _shelve);
  final GlobalKey _shelfPageKey = GlobalKey(debugLabel: 'shelf-page');
  OverlayEntry? _layer;
  SplashCubit? _splash;
  SplashReveal? _reveal;
  bool _readied = false;
  bool _launchPaneLoaded = false;
  bool _turning = false;

  @override
  void initState() {
    super.initState();
    _drag.hidden.addListener(_toggleLayer);
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _syncSensors());
    _tiltSetting = _tilt.watchTiltOn().listen((_) => _syncTilt());
    _widgetTaps = context
        .read<HomeWidgets>()
        .taps
        .where((route) => route == WidgetLink.pile)
        .listen((_) => _showDefaultPile());
    final splash = SplashScope.maybeOf(context);
    if (splash != null && splash.state != SplashStage.done) {
      _splash = splash;
      _reveal = SplashReveal(vsync: this);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shakeAllowed =
        !AppMotion.reduceMotion(context) &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    _tiltAllowed =
        _shakeAllowed &&
        MediaQuery.orientationOf(context) == Orientation.portrait;
    _syncSensors();
  }

  bool get _resumed => switch (WidgetsBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed => true,
    _ => false,
  };

  void _showDefaultPile() => context.read<PilesCubit>().select(Pile.defaultId);

  void _syncSensors() {
    _syncTilt();
    _syncShake();
  }

  void _syncShake() {
    final on = _shakeAllowed && _resumed && _turn.watched;
    final samples = _shakeSamples;
    if (on && samples == null) {
      _shakeDetector.reset();
      _shakeSamples = _shake.samples().listen(_shook, onError: (Object _) {});
    } else if (!on && samples != null) {
      samples.cancel().ignore();
      _shakeSamples = null;
    }
  }

  void _shook(ShakeSample sample) {
    final shake = _shakeDetector.add(sample);
    if (shake == null || _busy) return;
    if (shake.hard && _shake.smashOn && _smashCurrent()) return;
    _pileShake.wobble(shake.strength);
  }

  bool get _busy {
    final page = _pages.hasClients ? _pages.page : null;
    return _drag.isActive ||
        _drag.hidden.value != null ||
        (page != null && page != page.roundToDouble());
  }

  bool _smashCurrent() {
    final id = context.read<PilesCubit>().state.current?.id;
    return _panes[id]?.currentState?.smash() ?? false;
  }

  void _syncTilt() {
    final on = _tiltAllowed && _tilt.tiltOn && _resumed && _turn.watched;
    final samples = _tiltSamples;
    if (on && samples == null) {
      _tiltFilter.reset();
      _tiltSamples = _tilt.samples().listen(
        (sample) => _turn.tilt(_tiltFilter.add(sample)),
        onError: (Object _) {},
      );
    } else if (!on && samples != null) {
      samples.cancel().ignore();
      _tiltSamples = null;
      _turn.tilt(0);
    }
  }

  GlobalKey<_PilePaneState> _paneKey(String pileId) =>
      _panes[pileId] ??= GlobalKey(debugLabel: 'pile-$pileId');

  String? get _launchPileId =>
      context.read<PilesCubit>().state.piles.firstOrNull?.id;

  void _paneLoaded(String pileId) {
    if (pileId != _launchPileId) return;
    _launchPaneLoaded = true;
    _readyWhenLoaded();
  }

  void _readyWhenLoaded() {
    if (_splash == null || _readied) return;
    final desk = context.read<DeskCubit>().state;
    final piles = context.read<PilesCubit>().state;
    final pileLoaded = switch (piles.status) {
      PilesStatus.loading => false,
      PilesStatus.failure => true,
      PilesStatus.ready => piles.piles.isEmpty || _launchPaneLoaded,
    };
    if (desk.loaded && pileLoaded) _precacheThenReady(desk.books).ignore();
  }

  Future<void> _precacheThenReady(List<Book> desk) async {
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
    for (final book in desk) {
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
    final id = _launchPileId;
    if (id == null) return const [];
    return _panes[id]?.currentState?.splashTargets(overlay);
  }

  void _onPageChanged(int index) {
    if (_turning) return;
    final piles = context.read<PilesCubit>();
    if (index < piles.state.piles.length) {
      piles.select(piles.state.piles[index].id);
    } else {
      piles.showShelf();
    }
  }

  void _shelve(Book book, Rect from) {
    void landed() {
      if (!mounted) return;
      _shelf.pulse.value++;
      _toastShelved(book);
    }

    void fly() {
      if (!mounted) return;
      final calm = AppMotion.reduceMotion(context);
      final tab = _shelf.tabKey.currentContext?.findRenderObject();
      final Rect to;
      if (calm) {
        to = from;
      } else if (tab is RenderBox && tab.attached) {
        to = tab.localToGlobal(Offset.zero) & tab.size;
      } else {
        return landed();
      }
      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (_) => ShelfFlightLayer(
          book: book,
          calm: calm,
          from: from,
          to: to,
          onDone: () {
            entry
              ..remove()
              ..dispose();
            landed();
          },
        ),
      );
      Overlay.of(context).insert(entry);
    }

    final covered = ModalRoute.of(context)?.secondaryAnimation;
    if (covered == null || covered.isDismissed) return fly();
    void uncovered(AnimationStatus status) {
      if (!status.isDismissed) return;
      covered.removeStatusListener(uncovered);
      fly();
    }

    covered.addStatusListener(uncovered);
  }

  void _toastShelved(Book book) {
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(l10n.shelfShelved(book.title)),
          action: SnackBarAction(
            label: l10n.shelfSee,
            onPressed: () {
              _shelf.ring(book.id);
              context.read<PilesCubit>().showShelf();
            },
          ),
        ),
      );
  }

  double _shelfAway(int pileCount) {
    if (pileCount == 0) return 0;
    final page = _pages.hasClients && _pages.position.haveDimensions
        ? _pages.page!
        : context.read<PilesCubit>().state.currentIndex.toDouble();
    return (page - (pileCount - 1)).clamp(0, 1);
  }

  Widget _shelfChrome(int pileCount, Widget child) => ListenableBuilder(
    listenable: _pages,
    builder: (context, child) {
      final away = _shelfAway(pileCount);
      return IgnorePointer(
        ignoring: away > 0,
        child: ExcludeSemantics(
          excluding: away >= 1,
          child: Opacity(opacity: 1 - away, child: child),
        ),
      );
    },
    child: child,
  );

  Future<void> _showCurrent(PilesState state) async {
    if (!_pages.hasClients || state.piles.isEmpty) return;
    final target = state.currentIndex;
    if (_pages.page?.round() == target) return;
    _unzoom.stop();
    _zoom.reset();
    final far = ((_pages.page ?? 0) - target).abs() > 1;
    _turning = true;
    if (AppMotion.reduceMotion(context) || far) {
      _pages.jumpToPage(target);
    } else {
      await _pages.animateToPage(
        target,
        duration: AppMotion.standard,
        curve: AppMotion.standardCurve,
      );
    }
    _turning = false;
  }

  void _swipeEnded(DragEndDetails details) {
    final calm = AppMotion.reduceMotion(context);
    if (!_swipe.end(details, calm: calm) || !_zoom.zoomed) return;
    if (calm) return _zoom.reset();
    _unzoomFrom = _zoom.scale;
    _unzoom.forward(from: 0).ignore();
  }

  void _unzooming() {
    final t = AppMotion.standardCurve.transform(_unzoom.value);
    _zoom.scale = lerpDouble(_unzoomFrom, 1, t)!;
  }

  void _swipeCancelled() {
    _swipe.cancel(calm: AppMotion.reduceMotion(context));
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
    _pages.dispose();
    _deskBlock.dispose();
    _unzoom.dispose();
    _lifecycle?.dispose();
    _tiltSamples?.cancel().ignore();
    _tiltSetting?.cancel().ignore();
    _widgetTaps?.cancel().ignore();
    _shakeSamples?.cancel().ignore();
    _pileShake.dispose();
    _turn.dispose();
    _zoom.dispose();
    _shelf.dispose();
    _reveal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final margin = EdgeInsets.symmetric(horizontal: spacing.screenMargin);
    final piles = context.watch<PilesCubit>().state.piles;
    final edges = MediaQuery.systemGestureInsetsOf(context);
    final width = MediaQuery.sizeOf(context).width;
    bool swipesAt(Offset position) =>
        position.dx >= edges.left &&
        position.dx <= width - edges.right &&
        _swipe.allowsAt(position);
    final body = RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: {
        PileSwipeRecognizer:
            GestureRecognizerFactoryWithHandlers<PileSwipeRecognizer>(
              () => PileSwipeRecognizer(debugOwner: this),
              (swipe) => swipe
                ..allowedAt = swipesAt
                ..onStart = _swipe.start
                ..onUpdate = _swipe.update
                ..onRelease = _swipeEnded
                ..onCancel = _swipeCancelled,
            ),
      },
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: margin.copyWith(top: spacing.lg, bottom: spacing.md),
              child: const SplashChrome(child: PileTopBar()),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: KeyedSubtree(
                      key: _drag.pileKey,
                      child: PageView.builder(
                        controller: _pages,
                        physics: const NeverScrollableScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        ),
                        scrollBehavior: ScrollConfiguration.of(context)
                            .copyWith(overscroll: false),
                        onPageChanged: _onPageChanged,
                        itemCount: piles.isEmpty ? 0 : piles.length + 1,
                        findChildIndexCallback: (key) {
                          if (key == _shelfPageKey) return piles.length;
                          final index = piles.indexWhere(
                            (pile) => _panes[pile.id] == key,
                          );
                          return index < 0 ? null : index;
                        },
                        itemBuilder: (context, index) => index == piles.length
                            ? KeyedSubtree(
                                key: _shelfPageKey,
                                child: ShelfView(
                                  ringed: _shelf.ringed,
                                  onToPile: () => context
                                      .read<PilesCubit>()
                                      .select(piles.first.id),
                                ),
                              )
                            : _PilePane(
                                key: _paneKey(piles[index].id),
                                pile: piles[index],
                                deskBlock: _deskBlock,
                                onLoaded: _paneLoaded,
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: _shelfChrome(
                      piles.length,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          IgnorePointer(
                            child: Padding(
                              padding: margin.copyWith(bottom: spacing.lg),
                              child: const PileCounter.placeholder(),
                            ),
                          ),
                          _SizeReporter(
                            onHeight: (height) {
                              _deskBlock.value = height;
                              _zoom.room = height;
                            },
                            child: _ZoomChrome(
                              zoom: _zoom,
                              lifted: _drag.hidden,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: margin,
                                    child: const SplashChrome(
                                      child: SeasonThemeCard(),
                                    ),
                                  ),
                                  Padding(
                                    padding: margin,
                                    child: const SplashChrome(child: Desk()),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (ChristmasDecor.on(context))
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: CompositedTransformFollower(
                          link: _drag.deskLink,
                          showWhenUnlinked: false,
                          targetAnchor: Alignment.topRight,
                          offset: Offset(
                            -ChristmasSanta.fromRight(
                              MediaQuery.sizeOf(context).width -
                                  margin.horizontal,
                            ),
                            -ChristmasSanta.edge,
                          ),
                          child: _ZoomChrome(
                            zoom: _zoom,
                            lifted: _drag.hidden,
                            child: SplashChrome(
                              child: _shelfChrome(
                                piles.length,
                                ChristmasSanta(
                                  label: context.l10n.christmasSanta,
                                  onTap: () =>
                                      Haptics.of(context).light().ignore(),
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
          ],
        ),
      ),
    );
    Widget scaffold(Color background) => Scaffold(
      backgroundColor: background,
      floatingActionButton: _shelfChrome(
        piles.length,
        _ZoomChrome(
          zoom: _zoom,
          child: const SplashChrome(child: PileAddButton()),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: body,
    );
    final reveal = _reveal;
    final splash = _splash;
    final page = MultiBlocListener(
      listeners: [
        BlocListener<PilesCubit, PilesState>(
          listenWhen: (before, after) =>
              before.currentId != after.currentId ||
              before.shelfShown != after.shelfShown ||
              before.piles != after.piles,
          listener: (_, state) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _showCurrent(state),
            );
            _readyWhenLoaded();
          },
        ),
        BlocListener<DeskCubit, DeskState>(
          listenWhen: (before, after) => before.loaded != after.loaded,
          listener: (_, _) => _readyWhenLoaded(),
        ),
      ],
      child: ShelfFlightScope(
        flight: _shelf,
        child: DeskDragScope(
          drag: _drag,
          child: PileSwipeScope(
            swipe: _swipe,
            child: PileTurnScope(
              turn: _turn,
              child: PileShakeScope(
                shake: _pileShake,
                child: PileZoomScope(
                  zoom: _zoom,
                  child: ThemeClock(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ThemeBackdrop(
                            safeTop: MediaQuery.paddingOf(context).top,
                            floorInset: PileAddButton.floorInset(context),
                          ),
                        ),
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
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (reveal == null || splash == null) return page;
    return Stack(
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
    );
  }
}

class _PilePane extends StatefulWidget {
  const new({
    required this.pile,
    required this.deskBlock,
    required this.onLoaded,
    super.key,
  });

  final Pile pile;
  final ValueListenable<double> deskBlock;
  final ValueChanged<String> onLoaded;

  @override
  State<_PilePane> createState() => _PilePaneState();
}

class _PilePaneState extends State<_PilePane> with TickerProviderStateMixin {
  late final PileCubit _cubit = PileCubit(
    books: context.read(),
    piles: context.read(),
    spineColors: context.read(),
    entitlements: context.read(),
    pileId: widget.pile.id,
    kind: widget.pile.kind,
  );
  late final _flight = PileFlight(vsync: this);
  final GlobalKey _bodyKey = GlobalKey(debugLabel: 'pile-body');
  final _snow = SnowCapTimeline();
  bool _reportedLoaded = false;
  StreamSubscription<Entitlement>? _limits;

  @override
  void initState() {
    super.initState();
    _limits = context.read<EntitlementService>().watch().listen(
      (_) => _limitChanged(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final piles = context.read<PilesCubit>().state;
      _land(piles);
      _seek(piles);
    });
  }

  void _limitChanged() {
    if (!mounted || !_cubit.limitChanged) return;
    PileZoomScope.read(context)?.reset();
    PileTurnScope.maybeOf(context)?.reset();
    if (AppMotion.reduceMotion(context)) return _cubit.entitlementChanged();
    _flight.run(_cubit.entitlementChanged);
  }

  void _land(PilesState piles) {
    final book = piles.landing;
    if (book == null || book.pileId != widget.pile.id) return;
    _cubit.justAdded(book.id, bought: piles.landingBought);
    context.read<PilesCubit>().landed();
  }

  void _seek(PilesState piles) {
    final book = piles.sought;
    if (book == null ||
        book.status == BookStatus.reading ||
        book.pileId != widget.pile.id) {
      return;
    }
    _cubit.seek(book.id);
    context.read<PilesCubit>().found();
  }

  void _loaded(PileState state) {
    if (_reportedLoaded || state.status == PileStatus.loading) return;
    _reportedLoaded = true;
    widget.onLoaded(widget.pile.id);
  }

  bool smash() {
    if (!_cubit.state.canSmash) return false;
    _cubit.smash();
    return true;
  }

  List<SplashTarget>? splashTargets(RenderBox overlay) {
    final state = _cubit.state;
    if (state.status != PileStatus.ready || state.scattered) return null;
    if (state.pile.isEmpty) return const [];
    final poses = _flight.report?.call();
    final pile = _bodyKey.currentContext?.findRenderObject();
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

  @override
  void dispose() {
    _limits?.cancel().ignore();
    _flight.dispose();
    _cubit.close().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final margin = EdgeInsets.symmetric(horizontal: spacing.screenMargin);
    final hidden = PileZoomScope.maybeOf(context)?.hidden ?? 0;
    return BlocProvider.value(
      value: _cubit,
      child: MultiBlocListener(
        listeners: [
          BlocListener<PileCubit, PileState>(
            listenWhen: (_, _) => !_reportedLoaded,
            listener: (_, state) => _loaded(state),
          ),
          BlocListener<PilesCubit, PilesState>(
            listenWhen: (before, after) => before.landing != after.landing,
            listener: (_, piles) => _land(piles),
          ),
          BlocListener<PilesCubit, PilesState>(
            listenWhen: (before, after) => before.sought != after.sought,
            listener: (_, piles) => _seek(piles),
          ),
        ],
        child: PileFlightScope(
          flight: _flight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: margin.copyWith(bottom: spacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _ZoomGrow(
                            hidden: hidden,
                            lifted: DeskDragScope.maybeOf(context)?.hidden,
                            child: SplashChrome(
                              child: PileCounter(kind: widget.pile.kind),
                            ),
                          ),
                          if (widget.pile.kind == PileKind.dong)
                            PositionedDirectional(
                              top: 0,
                              end: 0,
                              child: _ZoomChrome(
                                zoom: PileZoomScope.maybeOf(context),
                                child: const SplashChrome(child: GoalRing()),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (widget.pile.kind == PileKind.wish)
                      _ZoomChrome(
                        zoom: PileZoomScope.maybeOf(context),
                        child: SplashChrome(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AppSizes.explorePillMaxWidth,
                            ),
                            child: _WishPill(pileId: widget.pile.id),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ValueListenableBuilder<double>(
                valueListenable: widget.deskBlock,
                builder: (_, height, _) =>
                    SizedBox(height: height * (1 - hidden)),
              ),
              Expanded(
                child: SnowCapScope(
                  timeline: _snow,
                  child: KeyedSubtree(
                    key: _bodyKey,
                    child: PullToSync(child: _PileBody(pile: widget.pile)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WishPill extends StatelessWidget {
  const new({required this.pileId});

  final String pileId;

  @override
  Widget build(BuildContext context) {
    final filled = context.select<PileCubit, bool>(
      (cubit) => cubit.state.pile.isNotEmpty,
    );
    return filled ? ExplorePill(pileId: pileId) : const SizedBox.shrink();
  }
}

class _SizeReporter extends SingleChildRenderObjectWidget {
  const new({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSizeReporter renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderSizeReporter extends RenderProxyBox {
  new(this.onHeight);

  ValueChanged<double> onHeight;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _reported) return;
    _reported = height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}

class _PileBody extends StatelessWidget {
  const new({required this.pile});

  final Pile pile;

  static const ValueKey<String> _scatterKey = ValueKey('scatter');

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PileCubit>().state;
    final spacing = AppSpacing.of(context);
    return switch (state.status) {
      PileStatus.loading => const SizedBox.shrink(),
      PileStatus.failure => _Message(title: context.l10n.pileLoadFailed),
      PileStatus.ready when state.pile.isEmpty => switch ((
        pile.id == Pile.defaultId,
        pile.kind == PileKind.dong && ChristmasDecor.on(context),
      )) {
        (final main, true) => _Message(
          title: main
              ? context.l10n.pileEmptyTitle
              : context.l10n.pileNewEmptyTitle(pile.label(context.l10n)),
          body: context.l10n.christmasEmptyPileHint,
          art: const ChristmasEmptyPile(),
        ),
        (true, false) => _Message(
          title: context.l10n.pileEmptyTitle,
          body: context.l10n.pileEmptyBody,
        ),
        (false, false) => _Message(
          title: context.l10n.pileNewEmptyTitle(pile.label(context.l10n)),
          body: pile.kind == PileKind.wish
              ? context.l10n.exploreEmptyWish(pile.label(context.l10n))
              : context.l10n.pileNewEmptyBody,
          action: pile.kind == PileKind.wish
              ? ExploreStartButton(pileId: pile.id)
              : null,
        ),
      },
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
            child: _ZoomChrome(
              zoom: PileZoomScope.maybeOf(context),
              child: SplashChrome(child: _Actions(state: state)),
            ),
          ),
          if (!state.rearranging)
            Positioned(
              top: spacing.sm + AppSizes.pileActionBarHeight + spacing.sm,
              left: spacing.screenMargin,
              right: spacing.screenMargin,
              child: _ZoomChrome(
                zoom: PileZoomScope.maybeOf(context),
                child: SplashChrome(
                  child: OverflowCard(
                    cap: state.overflow.isEmpty || state.overflowCardClosed
                        ? null
                        : context.read<EntitlementService>().maxBooksPerPile(
                            pile.kind,
                          ),
                    onClose: context.read<PileCubit>().closeOverflowCard,
                  ),
                ),
              ),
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
    final bottomInset = PileAddButton.floorInset(context);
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
              topInset: AppSizes.pileActionBarHeight + spacing.sm,
              start: state.smashFrom,
              ageOf: state.ageOf,
              landing: state.landing,
              onLandingStarted: cubit.landingStarted,
              onSettled: (positions) => cubit.scattered(positions).ignore(),
              rearranging: state.rearranging,
              onGather: gather,
              sought: state.sought,
              onFound: cubit.found,
            )
          : PileView(
              key: ValueKey('stack/${state.arrangement}'),
              books: state.scatter.isEmpty && state.overflow.isEmpty
                  ? state.pile
                  : state.stack,
              bottomInset: bottomInset,
              topInset: AppSizes.pileActionBarHeight + spacing.sm,
              ageOf: state.ageOf,
              daysOf: state.daysOf,
              landing: state.landing,
              landingBought: state.landingBought,
              onLandingStarted: cubit.landingStarted,
              smashing: state.smashRequested,
              onSmash: cubit.smashFrom,
              floor: state.floor,
              floorPositions: state.scatter,
              spilled: state.spilled,
              onLanded: (id) => cubit.spillsOnLanding
                  ? _arrange(context, () => cubit.landed(id))
                  : cubit.landed(id),
              rearranging: state.rearranging,
              onMoved: cubit.moveInStack,
              onGather: gather,
              sought: state.sought,
              onFound: cubit.found,
            ),
    );
  }
}

void _arrange(BuildContext context, VoidCallback change) {
  PileZoomScope.read(context)?.reset();
  PileTurnScope.maybeOf(context)?.reset();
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
      onRearrange: canArrange
          ? () {
              PileZoomScope.read(context)?.reset();
              PileTurnScope.maybeOf(context)?.reset();
              cubit.startRearranging();
            }
          : null,
    );
  }
}

class _Message extends StatelessWidget {
  const new({required this.title, this.body, this.art, this.action});

  final String title;
  final String? body;
  final Widget? art;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final message = SplashChrome(
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: spacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: spacing.sm,
            children: [
              ?art,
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
              ?action,
            ],
          ),
        ),
      ),
    );
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      clipBehavior: Clip.none,
      slivers: [SliverFillRemaining(hasScrollBody: false, child: message)],
    );
  }
}

class _ZoomChrome extends StatelessWidget {
  const new({required this.zoom, required this.child, this.lifted});

  final PileZoom? zoom;
  final ValueListenable<String?>? lifted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final zoom = this.zoom;
    if (zoom == null) return child;
    return ListenableBuilder(
      listenable: Listenable.merge([zoom, ?lifted]),
      builder: (context, child) {
        final hidden = lifted?.value == null ? zoom.hidden : 0.0;
        return IgnorePointer(
          ignoring: hidden > 0,
          child: ExcludeSemantics(
            excluding: hidden >= 1,
            child: AnimatedOpacity(
              opacity: 1 - hidden,
              duration: AppMotion.pileZoomChromeFade,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _ZoomGrow extends StatelessWidget {
  const new({required this.hidden, required this.child, this.lifted});

  final double hidden;
  final ValueListenable<String?>? lifted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lifted = this.lifted;
    Widget grown(double hidden) => Transform.scale(
      scale: 1 + (AppMotion.pileZoomCounterGrow - 1) * hidden,
      alignment: AlignmentDirectional.topStart,
      child: child,
    );
    if (lifted == null) return grown(hidden);
    return ValueListenableBuilder<String?>(
      valueListenable: lifted,
      builder: (context, book, _) => grown(book == null ? hidden : 0),
    );
  }
}
