import 'dart:async';

import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SyncCubit extends Cubit<SyncStatus> {
  new(this._sync) : super(_sync.status) {
    _statuses = _sync.watchStatus().listen(emit);
  }

  final SyncService _sync;
  late final StreamSubscription<SyncStatus> _statuses;

  Future<void> syncNow() => _sync.syncNow();

  @override
  Future<void> close() async {
    await _statuses.cancel();
    await super.close();
  }
}
