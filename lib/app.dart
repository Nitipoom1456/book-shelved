import 'package:book_shelved/core/data/covers/cover_keeper.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/routing/app_router.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:book_shelved/features/splash/splash_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class App extends StatefulWidget {
  const new({
    super.key,
    this.repositories = const [],
    this.glassQuality,
    this.splash,
  });

  final List<RepositoryProvider<Object>> repositories;
  final ValueListenable<GlassQuality>? glassQuality;
  final SplashCubit? splash;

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
    final app = MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (context) => context.l10n.appName,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      builder: (context, child) => ValueListenableBuilder(
        valueListenable: widget.glassQuality ?? _blur,
        builder: (context, quality, _) => GlassQualityScope(
          quality: quality,
          child: switch (widget.splash) {
            final splash? => SplashScope(splash: splash, child: child!),
            null => child!,
          },
        ),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
    if (widget.repositories.isEmpty) return app;
    return MultiRepositoryProvider(
      providers: widget.repositories,
      child: CoverKeeper(child: app),
    );
  }
}
