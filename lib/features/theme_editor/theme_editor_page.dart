import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/platform/system_bars.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/themes/theme_backdrop.dart';
import 'package:book_shelved/core/design_system/themes/theme_tile.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/core/themes/theme_names.dart';
import 'package:book_shelved/core/themes/theme_photo_maker.dart';
import 'package:book_shelved/features/theme_editor/theme_editor_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ThemeEditorPage extends StatelessWidget {
  const new({this.makePhoto = ThemePhotoMaker.fromFile, super.key});

  final Future<MadeThemePhoto?> Function(String path) makePhoto;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ThemeEditorCubit(
      themes: context.read(),
      store: context.read(),
      photos: context.read(),
      books: context.read(),
      makePhoto: makePhoto,
    ),
    child: const _Preview(),
  );
}

class _Preview extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = context.select<ThemeEditorCubit, AppTheme>((c) => c.preview);
    return Theme(
      data: theme.data(MediaQuery.platformBrightnessOf(context)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ThemeBackdrop(safeTop: MediaQuery.paddingOf(context).top),
          const _Editor(),
        ],
      ),
    );
  }
}

class _Editor extends StatelessWidget {
  const new();

  static const _panelShare = 0.62;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        systemOverlayStyle: SystemBars.onCanvas(context),
        title: Text(context.l10n.themeMine),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(child: _SamplePile()),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: box.maxHeight * _panelShare,
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.screenMargin,
                    spacing.md,
                    spacing.screenMargin,
                    spacing.md,
                  ),
                  child: const GlassSurface(child: _Controls()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SamplePile extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final books = context.select<ThemeEditorCubit, List<Book>>(
      (c) => c.state.books,
    );
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.bottomCenter,
        child: Column(
          children: [
            for (final book in books)
              CustomPaint(
                size: SpineMetrics.size(book),
                painter: BookSpine.painterFor(context, book, ghost: 0),
              ),
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final state = context.watch<ThemeEditorCubit>().state;
    final cubit = context.read<ThemeEditorCubit>();
    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(spacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing.lg,
                children: [
                  SegmentedButton<ThemeEditorMode>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      foregroundColor: colors.textPrimary,
                      selectedBackgroundColor: colors.accentPrimary,
                      selectedForegroundColor: colors.textOnAccent,
                      side: BorderSide(color: colors.textTertiary),
                    ),
                    segments: [
                      ButtonSegment(
                        value: ThemeEditorMode.mix,
                        label: Text(l10n.themeEditorMix),
                      ),
                      ButtonSegment(
                        value: ThemeEditorMode.photo,
                        label: Text(l10n.themeEditorPhoto),
                      ),
                    ],
                    selected: {state.mode},
                    onSelectionChanged: (modes) => cubit.setMode(modes.single),
                  ),
                  ...switch (state.mode) {
                    ThemeEditorMode.mix => const [_Scenes(), _Palettes()],
                    ThemeEditorMode.photo => const [_Photo()],
                  },
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.sm,
              spacing.lg,
              spacing.lg,
            ),
            child: const _Save(),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const new({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.of(context).labelMedium
                .copyWith(color: AppColors.of(context).textSecondary),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: spacing.md,
            children: children,
          ),
        ),
      ],
    );
  }
}

const _swatch = Size.square(AppSizes.themeSwatch);

class _Scenes extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ThemeEditorCubit>();
    final chosen = context.select<ThemeEditorCubit, ThemeScene>(
      (c) => c.state.draft.scene,
    );
    return _Row(
      title: l10n.themeEditorBackground,
      children: [
        for (final scene in ThemeScene.values)
          ThemeTile(
            size: _swatch,
            label: switch (scene) {
              ThemeScene.still => l10n.themeSceneStill,
              ThemeScene.aurora => l10n.themeSceneAurora,
              ThemeScene.rain => l10n.themeRain,
              ThemeScene.dust => l10n.themeSceneDust,
              ThemeScene.snow => l10n.themeSceneSnow,
            },
            selected: scene == chosen,
            onTap: () => cubit.setScene(scene),
            child: ThemeBackdrop(
              painter: SceneBackgrounds.of(scene),
              still: true,
            ),
          ),
      ],
    );
  }
}

class _Palettes extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ThemeEditorCubit>();
    final brightness = MediaQuery.platformBrightnessOf(context);
    final chosen = context.select<ThemeEditorCubit, String>(
      (c) => c.state.draft.paletteId,
    );
    return _Row(
      title: l10n.themeEditorColors,
      children: [
        for (final theme in AppTheme.all)
          ThemeTile(
            size: _swatch,
            label: l10n.themeName(theme),
            selected: theme.id == chosen,
            onTap: () => cubit.setPalette(theme.id),
            child: Theme(data: theme.data(brightness), child: const _Colors()),
          ),
      ],
    );
  }
}

class _Colors extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 2, child: ColoredBox(color: colors.bgCanvas)),
        Expanded(child: ColoredBox(color: colors.borderSubtle)),
        Expanded(child: ColoredBox(color: colors.accentPrimary)),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final style = AppTypography.of(context).bodySecondary;
    final state = context.watch<ThemeEditorCubit>().state;
    final cubit = context.read<ThemeEditorCubit>();
    final photo = state.draft.photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.md,
      children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.textPrimary,
            side: BorderSide(color: colors.textTertiary),
            minimumSize: const Size.fromHeight(AppSizes.glassIconButton),
          ),
          onPressed: state.busy ? null : cubit.pickPhoto,
          icon: const Icon(Icons.photo_library_rounded),
          label: Text(
            photo == null ? l10n.themeEditorPick : l10n.themeEditorChange,
            textAlign: TextAlign.center,
          ),
        ),
        if (photo != null)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.themeEditorAccent,
                  style: AppTypography.of(context).labelMedium
                      .copyWith(color: colors.textSecondary),
                ),
                SizedBox(
                  width: double.infinity,
                  child: Slider.adaptive(
                    value: state.draft.accentShift,
                    min: -AppColors.accentNudge,
                    max: AppColors.accentNudge,
                    activeColor: colors.textTertiary,
                    inactiveColor: colors.textTertiary,
                    thumbColor: colors.accentPrimary,
                    onChanged: cubit.nudgeAccent,
                  ),
                ),
              ],
            ),
          ),
        Text(
          l10n.themeEditorPhotoStays,
          style: style.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _Save extends StatelessWidget {
  const new();

  Future<void> _save(BuildContext context) async {
    final themes = context.read<ThemeCubit>();
    final outcome = await context.read<ThemeEditorCubit>().save();
    if (!context.mounted) return;
    if (outcome == ThemeEditorOutcome.saved) context.pop();
    if (outcome != ThemeEditorOutcome.needsLifetime) return;
    await context.push('/paywall');
    themes.forgetWanted();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entitlements = context.read<EntitlementService>();
    final state = context.watch<ThemeEditorCubit>().state;
    return StreamBuilder(
      stream: entitlements.watch(),
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.of(context).sm,
        children: [
          if (state.problem case final problem?)
            Semantics(
              liveRegion: true,
              child: Text(
                switch (problem) {
                  ThemeEditorProblem.denied => l10n.themeEditorDenied,
                  ThemeEditorProblem.unreadable => l10n.themeEditorUnreadable,
                  ThemeEditorProblem.notSaved => l10n.detailSaveFailed,
                },
                textAlign: TextAlign.center,
                style: AppTypography.of(context).bodySecondary
                    .copyWith(color: AppColors.of(context).textPrimary),
              ),
            ),
          FilledButton(
            onPressed: state.canSave ? () => _save(context) : null,
            child: state.busy
                ? SizedBox.square(
                    dimension: AppSizes.inlineSpinner,
                    child: CircularProgressIndicator(
                      strokeWidth: AppSizes.inlineSpinnerStroke,
                      semanticsLabel: l10n.themeEditorBusy,
                    ),
                  )
                : Text(
                    entitlements.canUseCustomTheme
                        ? l10n.themeEditorSave
                        : l10n.themeEditorSaveLocked,
                    textAlign: TextAlign.center,
                  ),
          ),
        ],
      ),
    );
  }
}
