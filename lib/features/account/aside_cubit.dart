import 'dart:async';

import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AsideCubit extends Cubit<int> {
  new(this._sync) : super(0) {
    _counts = _sync.watchAside().listen(emit);
  }

  final SyncService _sync;
  late final StreamSubscription<int> _counts;

  Future<void> bringBack() => _sync.bringBack();

  @override
  Future<void> close() async {
    await _counts.cancel();
    await super.close();
  }
}
