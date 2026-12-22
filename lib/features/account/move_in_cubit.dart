import 'dart:async';

import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef MoveInState = ({SyncStatus status, MoveIn? moveIn});

class MoveInCubit extends Cubit<MoveInState> {
  new(this._sync) : super((status: _sync.status, moveIn: _sync.moveIn)) {
    _statuses = _sync.watchStatus().listen(
      (status) => emit((status: status, moveIn: state.moveIn)),
    );
    _moves = _sync.watchMoveIn().listen(
      (moveIn) => emit((status: state.status, moveIn: moveIn)),
    );
  }

  final SyncService _sync;
  late final StreamSubscription<SyncStatus> _statuses;
  late final StreamSubscription<MoveIn?> _moves;

  Future<void> answer({required bool merge}) => _sync.answer(merge: merge);

  @override
  Future<void> close() async {
    await Future.wait([_statuses.cancel(), _moves.cancel()]);
    await super.close();
  }
}
