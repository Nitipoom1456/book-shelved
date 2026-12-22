enum SyncStatus { off, syncing, synced, offline, failed }

abstract interface class SyncService {
  SyncStatus get status;

  Stream<SyncStatus> watchStatus();

  Future<void> syncNow();
}
