import 'dart:io';

import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/drift/drift_explore_repository.dart';
import 'package:book_shelved/core/data/drift/drift_pile_repository.dart';
import 'package:book_shelved/core/data/drift/drift_reading_goal_repository.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/sync/api_sync_service.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:drift/native.dart';

import 'app_dependencies.dart';
import 'fake_sync_server.dart';

class Device {
  new(FakeSyncServer server, DateTime Function() now)
    : connection = SyncConnection(server) {
    auth.user = const Account(id: 'reader', providers: {SignInProvider.google});
    books = DriftBookRepository(
      database,
      now: now,
      coverFolder: '${folder.path}/covers',
    );
    piles = DriftPileRepository(database, now: now);
    explore = DriftExploreRepository(database, now: now);
    goals = DriftReadingGoalRepository(database, now: now);
    final api = ApiClient(Uri.parse('https://api.test'), adapter: connection);
    sync = ApiSyncService(
      database: database,
      api: api,
      photos: server.photoSync(database, api, folder: folder.path),
      auth: auth,
      entitlements: entitlements,
    );
  }

  final Directory folder = Directory.systemTemp.createTempSync('device');
  final AppDatabase database = AppDatabase(NativeDatabase.memory());
  final SyncConnection connection;
  final auth = FakeAuth();
  final entitlements = LocalEntitlementService(initial: Entitlement.lifetime);
  late final DriftBookRepository books;
  late final DriftPileRepository piles;
  late final DriftExploreRepository explore;
  late final DriftReadingGoalRepository goals;
  late final ApiSyncService sync;

  ApiSyncService signedInTo(FakeSyncServer server, {String as = 'other'}) {
    final api = ApiClient(
      Uri.parse('https://api.test'),
      adapter: SyncConnection(server),
    );
    return ApiSyncService(
      database: database,
      api: api,
      photos: server.photoSync(database, api, folder: folder.path),
      auth: auth
        ..user = Account(id: as, providers: const {SignInProvider.apple}),
      entitlements: entitlements,
    );
  }

  Future<SyncStatus> run() async {
    await sync.syncNow();
    return sync.status;
  }

  Future<Set<String>> titles() async => {
    for (final book in await books.booksWithStatus(BookStatus.values.toSet()))
      book.title,
  };

  Future<int> unsent() async => (await (database.select(
    database.books,
  )..where((b) => b.unsent)).get()).length;

  Future<void> close() async {
    await sync.close();
    await database.close();
    folder.deleteSync(recursive: true);
  }
}
