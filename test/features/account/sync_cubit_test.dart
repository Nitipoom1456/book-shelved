import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/features/account/sync_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late FakeSync sync;

  setUp(() => sync = FakeSync()..status = SyncStatus.synced);

  blocTest<SyncCubit, SyncStatus>(
    'starts with the current status and follows the service',
    build: () => SyncCubit(sync),
    act: (cubit) async {
      await pumpEventQueue();
      sync.show(SyncStatus.offline);
      await pumpEventQueue();
    },
    expect: () => [SyncStatus.synced, SyncStatus.offline],
  );

  blocTest<SyncCubit, SyncStatus>(
    'syncs on request',
    build: () => SyncCubit(sync),
    act: (cubit) => cubit.syncNow(),
    verify: (_) => expect(sync.asked, 1),
  );
}
