import 'package:book_shelved/core/data/covers/cover_keeper.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/platform/system_bars.dart';
import 'package:book_shelved/core/design_system/spine/spine_photo_keeper.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/routing/app_router.dart';
import 'package:book_shelved/core/spine_finishes/spine_finish_keeper.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/features/reading_goal/reading_goal_cubit.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:book_shelved/features/splash/splash_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class App extends StatefulWidget {
  const new({
    super.key,
    this.repositories = const [],
    this.glassQuality,
    this.splash,
    this.now = DateTime.now,
  });

  final List<RepositoryProvider<Object>> repositories;
  final ValueListenable<GlassQuality>? glassQuality;
  final SplashCubit? splash;
  final DateTime Function() now;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  static final ValueListenable<GlassQuality> _blur = ValueNotifier(
    GlassQuality.blur,
  );
  late final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repositories.isEmpty) return _app(AppTheme.paper);
    return MultiRepositoryProvider(
      providers: widget.repositories,
      child: SpinePhotoKeeper(
        child: SpineFinishKeeper(
          child: CoverKeeper(
            child: MultiBlocProvider(
              providers: [
                BlocProvider(
                  create: (context) => ThemeCubit(
                    context.read(),
                    context.read(),
                    now: widget.now,
                  ),
                ),
                BlocProvider(
                  create: (context) => ReadingGoalCubit(
                    books: context.read(),
                    goals: context.read(),
                    entitlements: context.read(),
                    clock: widget.now,
                  ),
                ),
              ],
              child: BlocBuilder<ThemeCubit, ThemeState>(
                buildWhen: (previous, next) => previous.active != next.active,
                builder: (context, state) => _app(state.active),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _app(AppTheme theme) {
    return MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (context) => context.l10n.appName,
      theme: theme.data(Brightness.light),
      darkTheme: theme.data(Brightness.dark),
      themeMode: theme.mode,
      builder: (context, child) => ValueListenableBuilder(
        valueListenable: widget.glassQuality ?? _blur,
        builder: (context, quality, _) => GlassQualityScope(
          quality: quality,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemBars.onCanvas(context),
            child: switch (widget.splash) {
              final splash? => SplashScope(splash: splash, child: child!),
              null => child!,
            },
          ),
        ),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
