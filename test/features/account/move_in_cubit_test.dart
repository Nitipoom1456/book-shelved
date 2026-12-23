import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/features/account/aside_cubit.dart';
import 'package:book_shelved/features/account/move_in_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late FakeSync sync;

  setUp(() => sync = FakeSync()..status = SyncStatus.waiting);

  blocTest<MoveInCubit, MoveInState>(
    'follows the status and the upload together',
    build: () => MoveInCubit(sync),
    act: (cubit) async {
      await pumpEventQueue();
      sync
        ..show(SyncStatus.syncing)
        ..move((sent: 1, total: 2));
    },
    skip: 1,
    expect: () => [
      (status: SyncStatus.syncing, moveIn: null),
      (status: SyncStatus.syncing, moveIn: (sent: 1, total: 2)),
    ],
  );

  blocTest<MoveInCubit, MoveInState>(
    'passes the answer on',
    build: () => MoveInCubit(sync),
    act: (cubit) => cubit.answer(merge: false),
    verify: (_) => expect(sync.answers, [false]),
  );

  blocTest<AsideCubit, int>(
    'counts the books put aside and brings them back',
    setUp: () => sync.aside = 3,
    build: () => AsideCubit(sync),
    act: (cubit) async {
      await pumpEventQueue();
      await cubit.bringBack();
    },
    expect: () => [3, 0],
  );
}
