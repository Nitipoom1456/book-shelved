import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/data/drift/drift_reading_goal_repository.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/sync/api_sync_service.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';
import '../../helpers/fake_sync_server.dart';

const _reader = Account(id: 'reader', providers: {SignInProvider.google});
const _firstCall = 'GET /v1/sync/piles';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  void inTime(
    void Function(FakeAsync time, _Phone phone) body, {
    Account? user = _reader,
  }) => fakeAsync((time) {
    final phone = _Phone(user);
    phone.sync.start();
    time.flushMicrotasks();
    body(time, phone);
    phone.sync.close().ignore();
    phone.database.close().ignore();
    time.elapse(const Duration(seconds: 1));
  });

  test('syncs once when the app starts', () {
    inTime((time, phone) {
      time.elapse(ApiSyncService.settle * 3);
      expect(phone.sync.status, SyncStatus.synced);
      expect(phone.runs, 1);
    });
  });

  test('stays off while signed out, and starts at sign-in', () {
    inTime(user: null, (time, phone) {
      time.elapse(ApiSyncService.settle * 3);
      expect(phone.sync.status, SyncStatus.off);
      expect(phone.server.calls, isEmpty);

      phone.auth.show(_reader);
      time.elapse(ApiSyncService.settle);
      expect(phone.sync.status, SyncStatus.synced);

      phone.auth.show(null);
      time.elapse(ApiSyncService.settle);
      expect(phone.sync.status, SyncStatus.off);
    });
  });

  test('syncs when the app comes back', () {
    inTime((time, phone) {
      time.elapse(ApiSyncService.settle);
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(binding.handleAppLifecycleStateChanged);
      time.elapse(ApiSyncService.settle);
      expect(phone.runs, 2);
    });
  });

  test('sends several edits together once they settle', () {
    inTime((time, phone) {
      time.elapse(ApiSyncService.settle);
      for (var i = 0; i < 4; i++) {
        phone.books.addBook(NewBook(title: 'Book $i')).ignore();
        time.elapse(ApiSyncService.settle ~/ 2);
      }
      expect(phone.runs, 1);
      time.elapse(ApiSyncService.settle * 5);
      expect(phone.runs, 2);
      expect(phone.server.rows('books'), hasLength(4));
    });
  });

  test('sends a new goal by itself', () {
    inTime((time, phone) {
      time.elapse(ApiSyncService.settle);
      DriftReadingGoalRepository(phone.database)
          .setGoal(
            GoalPlan(kind: GoalKind.books, target: 1, dueOn: DateTime(2027)),
          )
          .ignore();
      time.elapse(ApiSyncService.settle * 2);
      expect(phone.server.rows('goals'), hasLength(1));
    });
  });

  test('tries again by itself, less and less often', () {
    inTime((time, phone) {
      time.elapse(ApiSyncService.settle);
      phone.connection.online = false;
      phone.sync.syncNow().ignore();
      time.elapse(ApiSyncService.settle);
      expect(phone.sync.status, SyncStatus.offline);

      time.elapse(const Duration(hours: 1));
      expect(phone.lost, inInclusiveRange(12, 18));

      phone.connection.online = true;
      time.elapse(ApiSyncService.longestRetry);
      expect(phone.sync.status, SyncStatus.synced);
      final settled = phone.runs;
      time.elapse(const Duration(hours: 1));
      expect(phone.runs, settled);
    });
  });

  test('a refused row is not sent again and again', () {
    inTime((time, phone) {
      time.elapse(ApiSyncService.settle);
      phone.server.refuses = (table, _) => table == 'books';
      phone.books.addBook(const NewBook(title: 'Bad')).ignore();
      time.elapse(const Duration(hours: 1));

      expect(phone.sync.status, SyncStatus.failed);
      expect(
        phone.server.calls.where((call) => call == 'POST /v1/sync/books'),
        hasLength(1),
      );
    });
  });

  test('an unanswered question is not asked again by itself', () {
    inTime(user: null, (time, phone) {
      phone.server.holdBook('Account');
      phone.books.addBook(const NewBook(title: 'Mine')).ignore();
      time.elapse(ApiSyncService.settle);
      phone.server.calls.clear();
      phone.auth.show(_reader);
      time.elapse(ApiSyncService.settle);
      expect(phone.sync.status, SyncStatus.waiting);
      expect(phone.server.calls, ['GET /v1/sync/books']);

      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      phone.books.addBook(const NewBook(title: 'Another')).ignore();
      time.elapse(ApiSyncService.longestRetry);
      expect(phone.server.calls, hasLength(1));

      phone.auth.show(null);
      time.flushMicrotasks();
      expect(phone.sync.status, SyncStatus.off);
      phone.auth.show(_reader);
      time.elapse(ApiSyncService.settle);
      expect(phone.sync.status, SyncStatus.waiting);
    });
  });
}

class _Phone {
  new(Account? user) {
    auth.user = user;
    connection.before = (_) {
      if (!connection.online) lost++;
    };
  }

  final server = FakeSyncServer();
  final AppDatabase database = AppDatabase(NativeDatabase.memory());
  final auth = FakeAuth();
  int lost = 0;
  late final connection = SyncConnection(server);
  late final books = DriftBookRepository(database);
  late final api = ApiClient(
    Uri.parse('https://api.test'),
    adapter: connection,
  );
  late final sync = ApiSyncService(
    database: database,
    api: api,
    auth: auth,
    entitlements: LocalEntitlementService(initial: Entitlement.lifetime),
    photos: server.photoSync(database, api),
  );

  int get runs => server.calls.where((call) => call == _firstCall).length;
}
