import 'dart:async';
import 'dart:io';

import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/auth/api_auth_repository.dart';
import 'package:book_shelved/core/auth/auth_config.dart';
import 'package:book_shelved/core/auth/auth_repository.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/google_books_catalog.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/covers/file_cover_cache.dart';
import 'package:book_shelved/core/data/covers/image_picker_cover_photo_store.dart';
import 'package:book_shelved/core/data/demo/demo_seeder.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/drift/drift_explore_repository.dart';
import 'package:book_shelved/core/data/drift/drift_pile_repository.dart';
import 'package:book_shelved/core/data/drift/drift_reading_goal_repository.dart';
import 'package:book_shelved/core/data/explore/explore_repository.dart';
import 'package:book_shelved/core/data/photos/photo_folder.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/reading_goal_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/data/spine/spine_photo_store.dart';
import 'package:book_shelved/core/design_system/glass/auto_glass_quality.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/entitlement/revenue_cat_entitlement_service.dart';
import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:book_shelved/core/home_widget/plugin_home_widgets.dart';
import 'package:book_shelved/core/motion/sensor_shake.dart';
import 'package:book_shelved/core/motion/sensor_tilt.dart';
import 'package:book_shelved/core/motion/shake.dart';
import 'package:book_shelved/core/motion/tilt.dart';
import 'package:book_shelved/core/notifications/anniversary_reminders.dart';
import 'package:book_shelved/core/notifications/notification_scheduler.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/plugin_local_notifier.dart';
import 'package:book_shelved/core/share/image_share.dart';
import 'package:book_shelved/core/sound/audio_gong.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:book_shelved/core/stores/launcher_bookstores.dart';
import 'package:book_shelved/core/sync/api_sync_service.dart';
import 'package:book_shelved/core/sync/photo_sync.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/core/themes/prefs_theme_store.dart';
import 'package:book_shelved/core/themes/theme_store.dart';
import 'package:book_shelved/features/home_widget/pile_widget_publisher.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/reading_goal/pile_recorder.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:book_shelved/features/wrapped/wrapped_reminders.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

const _loadDemoData = bool.fromEnvironment('LOAD_DEMO_DATA');
const _googleBooksApiKey = String.fromEnvironment('GOOGLE_BOOKS_API_KEY');
const _glassQuality = String.fromEnvironment('GLASS_QUALITY');

Future<void> bootstrap({
  AppDatabase? database,
  bool seedDemoData = kDebugMode || _loadDemoData,
  http.Client? client,
  Directory? coverFolder,
  Directory? spineFolder,
  Directory? documents,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final splash = SplashCubit();
  final db = database ?? AppDatabase(driftDatabase(name: 'book_shelved'));
  final appDocuments = documents ?? await getApplicationDocumentsDirectory();
  final coverPhotoFolder =
      '${appDocuments.path}/${ImagePickerCoverPhotoStore.folder}';
  final books = DriftBookRepository(db, coverFolder: coverPhotoFolder);
  final piles = DriftPileRepository(db);
  final goals = DriftReadingGoalRepository(db);
  if (seedDemoData) await DemoSeeder(books).seedIfEmpty();
  PileRecorder(books, goals).start();
  final gong = await AudioGong.load();
  final themes = await PrefsThemeStore.load(documents: appDocuments);
  final tilt = await SensorTilt.load();
  final shake = await SensorShake.load();
  final authConfig = AuthConfig.fromEnvironment();
  final stores = await LauncherBookstores.load(
    api: switch (authConfig.api) {
      final server? => ApiClient(server),
      _ => null,
    },
  );
  stores.start();
  late final NotificationScheduler notifications;
  notifications = NotificationScheduler(
    notifier: PluginLocalNotifier(),
    prefs: await NotificationScheduler.preferences(),
    sources: [
      AnniversaryReminders(
        books,
        usualHour: () => notifications.usualOpenHour(),
      ),
      MonthlyReminders(books, usualHour: () => notifications.usualOpenHour()),
      WrappedReminders(books),
    ],
    libraryChanges: books.watchLibrary(),
  );
  unawaited(notifications.start());
  final web = client ?? http.Client();
  final covers = await FileCoverCache.open(web, folder: coverFolder);
  final spines = await FileSpinePhotoStore.open(
    used: await books.spinePhotos(),
    folder: spineFolder,
  );
  final coverPhotos = ImagePickerCoverPhotoStore(
    documents: () async => appDocuments,
  );
  await coverPhotos.clearUnused(await books.coverPhotos());
  final auth = await ApiAuthRepository.load(authConfig);
  final revenueCat = await _revenueCat(auth);
  final entitlements = revenueCat ?? LocalEntitlementService.fromEnvironment();
  final homeWidgets = PluginHomeWidgets();
  PileWidgetPublisher(
    books: books,
    piles: piles,
    entitlements: entitlements,
    photos: spines,
    widgets: homeWidgets,
  ).start();
  final sync = ApiSyncService(
    database: db,
    api: auth.api,
    auth: auth,
    entitlements: entitlements,
    photos: PhotoSync(
      database: db,
      api: auth.api,
      storage: web,
      covers: PhotoFolder(Directory(coverPhotoFolder)),
      spines: spines.folder,
    ),
  )..start();
  runApp(
    App(
      splash: splash,
      glassQuality: _glass(splash),
      repositories: [
        RepositoryProvider<BookRepository>.value(value: books),
        RepositoryProvider<PileRepository>.value(value: piles),
        RepositoryProvider<ReadingGoalRepository>.value(value: goals),
        RepositoryProvider<ExploreRepository>.value(
          value: DriftExploreRepository(db),
        ),
        RepositoryProvider<CoverCache>.value(value: covers),
        RepositoryProvider<SpineColorService>.value(
          value: SpineColorService(books, coverImage: coverImagesFrom(covers)),
        ),
        RepositoryProvider<SpinePhotoStore>.value(value: spines),
        RepositoryProvider<BookCatalog>.value(
          value: GoogleBooksCatalog(web, apiKey: _googleBooksApiKey),
        ),
        RepositoryProvider<CoverPhotoStore>.value(value: coverPhotos),
        RepositoryProvider<EntitlementService>.value(value: entitlements),
        RepositoryProvider<LifetimeShop>.value(
          value: revenueCat ?? const ClosedLifetimeShop(),
        ),
        RepositoryProvider<AuthRepository>.value(value: auth),
        RepositoryProvider<SyncService>.value(value: sync),
        RepositoryProvider<Gong>.value(value: gong),
        RepositoryProvider<ThemeStore>.value(value: themes),
        RepositoryProvider<Tilt>.value(value: tilt),
        RepositoryProvider<Shake>.value(value: shake),
        RepositoryProvider<Bookstores>.value(value: stores),
        RepositoryProvider<Notifications>.value(value: notifications),
        RepositoryProvider<HomeWidgets>.value(value: homeWidgets),
        RepositoryProvider<WrappedSeason>.value(value: const WrappedSeason()),
        RepositoryProvider<ImageShare>.value(value: SystemImageShare()),
      ],
    ),
  );
}

Future<RevenueCatEntitlementService?> _revenueCat(AuthRepository auth) async {
  final apiKey = RevenueCatEntitlementService.keyFromEnvironment();
  if (apiKey.isEmpty || auth.providers.isEmpty) return null;
  if (kDebugMode && LocalEntitlementService.requested.isNotEmpty) return null;
  final service = await RevenueCatEntitlementService.load(auth, apiKey: apiKey);
  return service..start();
}

ValueListenable<GlassQuality> _glass(SplashCubit splash) {
  if (GlassQuality.values.asNameMap()[_glassQuality] case final forced?) {
    return ValueNotifier(forced);
  }
  final refreshRate =
      PlatformDispatcher.instance.implicitView?.display.refreshRate ?? 60;
  final auto = AutoGlassQuality(FrameBudget.forRefreshRate(refreshRate));
  if (!kDebugMode) {
    unawaited(
      splash.stream
          .firstWhere((stage) => stage == SplashStage.done)
          .then((_) => auto.watch()),
    );
  }
  return auto;
}
