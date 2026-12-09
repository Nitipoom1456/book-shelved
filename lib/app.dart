import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/routing/app_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class App extends StatefulWidget {
  const new({super.key, this.repositories = const []});

  final List<RepositoryProvider<Object>> repositories;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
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
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
    if (widget.repositories.isEmpty) return app;
    return MultiRepositoryProvider(providers: widget.repositories, child: app);
  }
}
