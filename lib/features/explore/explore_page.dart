import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:book_shelved/features/add_book/duplicate_flow.dart';
import 'package:book_shelved/features/add_book/widgets/duplicate_sheet.dart';
import 'package:book_shelved/features/explore/explore_cubit.dart';
import 'package:book_shelved/features/explore/explore_recommender.dart';
import 'package:book_shelved/features/explore/explore_visit.dart';
import 'package:book_shelved/features/explore/widgets/explore_actions.dart';
import 'package:book_shelved/features/explore/widgets/explore_details_sheet.dart';
import 'package:book_shelved/features/explore/widgets/explore_end.dart';
import 'package:book_shelved/features/explore/widgets/explore_stack.dart';
import 'package:book_shelved/features/explore/widgets/genre_picker.dart';
import 'package:book_shelved/features/explore/widgets/undo_toast.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ExplorePage extends StatelessWidget {
  const new({this.visit, this.now = DateTime.now, super.key});

  final ExploreVisit? visit;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final thai =
        Localizations.localeOf(context).languageCode == ExploreRecommender.thai;
    return BlocProvider(
      create: (context) => ExploreCubit(
        books: context.read(),
        piles: context.read(),
        explore: context.read(),
        catalog: context.read(),
        spineColors: context.read(),
        entitlements: context.read(),
        preferThai:
            thai || context.read<Bookstores>().region == StoreRegion.thailand,
        pileId: visit?.pileId ?? Pile.defaultWishId,
        now: now,
      )..start().ignore(),
      child: _ExploreScreen(visit: visit),
    );
  }
}

class _ExploreScreen extends StatefulWidget {
  const new({required this.visit});

  final ExploreVisit? visit;

  @override
  State<_ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<_ExploreScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<ExploreCubit>().resumed().ignore(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _askAbout(Book book) async {
    final cubit = context.read<ExploreCubit>();
    final choice = await resolveDuplicate(
      context,
      book: book,
      piles: cubit.state.piles,
      returnToPile: cubit.returnDuplicateToPile,
      buy: cubit.buyDuplicate,
    );
    if (cubit.isClosed) return;
    switch (choice) {
      case null:
        cubit.keepDuplicate();
      case DuplicateChoice.anotherCopy:
        await cubit.addAnotherCopy();
      case DuplicateChoice.goTo:
        await cubit.goToDuplicate();
      case DuplicateChoice.backToPile || DuplicateChoice.bought:
    }
  }

  Future<void> _openDetails() async {
    final cubit = context.read<ExploreCubit>();
    final card = cubit.state.top;
    if (card == null) return;
    final direction = await showExploreDetails(
      context,
      card: card,
      details: cubit.details(card.book),
    );
    if (direction == null || cubit.isClosed) return;
    if (cubit.state.top?.key == card.key) cubit.swipe(direction);
  }

  void _close() => Navigator.of(context).pop();

  void _saveFailed() => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(context.l10n.addBookSaveFailed)));

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final stage = context.select<ExploreCubit, ExploreStage>(
      (cubit) => cubit.state.stage,
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<ExploreCubit, ExploreState>(
          listenWhen: (before, after) => before.result != after.result,
          listener: (_, state) {
            widget.visit?.result = state.result;
            if (state.leaving != null) _close();
          },
        ),
        BlocListener<ExploreCubit, ExploreState>(
          listenWhen: (before, after) =>
              before.duplicate == null && after.duplicate != null,
          listener: (_, state) => _askAbout(state.duplicate!).ignore(),
        ),
        BlocListener<ExploreCubit, ExploreState>(
          listenWhen: (before, after) => before.failures != after.failures,
          listener: (_, _) => _saveFailed(),
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.lg,
              vertical: spacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: spacing.lg,
              children: [
                _Header(onClose: _close),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.sm),
                    child: switch (stage) {
                      ExploreStage.loading => const _Loading(),
                      ExploreStage.picking => const GenrePicker(),
                      ExploreStage.ready => _Cards(
                        onOpen: () => _openDetails().ignore(),
                        onLeave: _close,
                      ),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const new({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final cubit = context.read<ExploreCubit>();
    final (stage, left, perDay, canUndo) = context
        .select<ExploreCubit, (ExploreStage, int?, int?, bool)>(
          (cubit) => (
            cubit.state.stage,
            cubit.state.left,
            cubit.state.perDay,
            cubit.state.canUndo,
          ),
        );
    final cards = stage == ExploreStage.ready;
    return Row(
      children: [
        _RoundButton(
          icon: Icons.close,
          tooltip: l10n.exploreClose,
          onPressed: onClose,
        ),
        Expanded(
          child: Text(
            switch ((left, perDay)) {
              (0, final limit?) when cards => l10n.exploreUsedUp(limit),
              (final left?, final limit?) when cards => l10n.exploreLeft(
                left,
                limit,
              ),
              _ => '',
            },
            textAlign: TextAlign.center,
            style: AppTypography.of(context).labelMedium
                .copyWith(color: colors.textSecondary),
          ),
        ),
        Visibility.maintain(
          visible: cards,
          child: _RoundButton(
            icon: Icons.undo,
            tooltip: l10n.exploreUndo,
            onPressed: canUndo ? () => cubit.undo().ignore() : null,
          ),
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => GlassSurface(
    borderRadius: BorderRadius.circular(AppRadii.of(context).full),
    child: SizedBox.square(
      dimension: AppSizes.glassIconButton,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    ),
  );
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.of(context).lg,
      children: [
        const SizedBox.square(
          dimension: AppSizes.inlineSpinner,
          child: CircularProgressIndicator(
            strokeWidth: AppSizes.inlineSpinnerStroke,
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            context.l10n.exploreLoading,
            textAlign: TextAlign.center,
            style: AppTypography.of(context).bodySecondary
                .copyWith(color: AppColors.of(context).textSecondary),
          ),
        ),
      ],
    ),
  );
}

class _Cards extends StatelessWidget {
  const new({required this.onOpen, required this.onLeave});

  final VoidCallback onOpen;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final cubit = context.read<ExploreCubit>();
    final state = context.watch<ExploreCubit>().state;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final stack = Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: landscape
                  ? double.infinity
                  : AppSizes.exploreCardMaxWidth,
              maxHeight: AppSizes.exploreCardMaxHeight,
            ),
            child: ExploreStack(
              top: state.top,
              next: state.next,
              last: state.last,
              haveGoesTo: l10n.exploreGoesTo(
                state.mainPile?.label(l10n) ?? l10n.pileMainName,
              ),
              onSwipe: cubit.swipe,
              onOpen: onOpen,
              end: ExploreEnd(
                state: state,
                onUpgrade: () => context.push('/paywall').ignore(),
                onRetry: () => cubit.retry().ignore(),
                onLeave: onLeave,
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: UndoToast(
            step: state.last,
            wishPile: state.wishPile,
            mainPile: state.mainPile,
            onUndo: () => cubit.undo().ignore(),
          ),
        ),
      ],
    );
    final actions = Visibility(
      visible: state.top != null,
      maintainState: true,
      maintainAnimation: true,
      maintainSize: true,
      child: ExploreActions(
        axis: landscape ? Axis.vertical : Axis.horizontal,
        onSwipe: cubit.swipe,
      ),
    );
    final offline = state.offline && state.top != null
        ? _OfflineBanner(count: state.cards.length)
        : null;
    if (landscape) {
      return Row(
        spacing: spacing.xl,
        children: [
          Expanded(
            child: Column(
              spacing: spacing.md,
              children: [
                ?offline,
                Expanded(child: stack),
              ],
            ),
          ),
          actions,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.lg,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.exploreTitle,
            style: AppTypography.of(context).displayTitle
                .copyWith(color: AppColors.of(context).textPrimary),
          ),
        ),
        ?offline,
        Expanded(child: stack),
        actions,
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const new({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    return GlassSurface(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.lg,
          vertical: spacing.md,
        ),
        child: Row(
          spacing: spacing.sm,
          children: [
            Icon(
              Icons.wifi_off,
              size: AppSizes.inlineSpinner,
              color: colors.textPrimary,
            ),
            Expanded(
              child: Text(
                context.l10n.exploreOffline(count),
                style: AppTypography.of(context).labelMedium
                    .copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
