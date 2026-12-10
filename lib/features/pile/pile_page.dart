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

  @override
  void initState() {
    super.initState();
    _drag.hidden.addListener(_toggleLayer);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final margin = EdgeInsets.symmetric(horizontal: spacing.screenMargin);
    final screen = Scaffold(
      floatingActionButton: const PileAddButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: margin.copyWith(top: spacing.lg, bottom: spacing.lg),
              child: const PileHeader(),
            ),
            Padding(padding: margin, child: const Desk()),
            Expanded(
              child: KeyedSubtree(key: _drag.pileKey, child: const _PileBody()),
            ),
          ],
        ),
      ),
    );
    return DeskDragScope(
      drag: _drag,
      child: PileFlightScope(flight: _flight, child: screen),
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
            child: _Actions(state: state),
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
    return Center(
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
    );
  }
}
