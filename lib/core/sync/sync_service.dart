enum SyncStatus { off, waiting, syncing, synced, offline, failed }

typedef MoveIn = ({int sent, int total});

abstract interface class SyncService {
  SyncStatus get status;

  Stream<SyncStatus> watchStatus();

  MoveIn? get moveIn;

  Stream<MoveIn?> watchMoveIn();

  Future<void> syncNow();

  Future<void> answer({required bool merge});

  Stream<int> watchAside();

  Future<void> bringBack();
}
