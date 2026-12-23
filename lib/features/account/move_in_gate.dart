import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/features/account/move_in_cubit.dart';
import 'package:book_shelved/features/account/move_in_sheet.dart';
import 'package:book_shelved/features/splash/splash_scope.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class MoveInGate extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider(
    lazy: false,
    create: (context) => MoveInCubit(context.read()),
    child: _Gate(child: child),
  );
}

class _Gate extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  bool _due = false;
  bool _started = false;
  bool _afterSplash = false;
  bool _onTop = true;
  bool _open = false;

  static bool _asks(MoveInState state) => state.status == SyncStatus.waiting;

  static bool _wanted(MoveInState state) =>
      _asks(state) || state.moveIn != null;

  static bool _begins(MoveInState before, MoveInState state) =>
      (!_asks(before) && _asks(state)) ||
      (before.moveIn == null && state.moveIn != null);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onTop = ModalRoute.isCurrentOf(context) ?? true;
    if (!_started) {
      _started = true;
      final state = context.read<MoveInCubit>().state;
      final moveIn = state.moveIn;
      _due = _asks(state) || (moveIn != null && moveIn.sent < moveIn.total);
      unawaited(
        SplashScope.over(context).then((_) {
          _afterSplash = true;
          return _raise();
        }),
      );
    }
    unawaited(_raise());
  }

  bool get _ready =>
      mounted &&
      _due &&
      !_open &&
      _afterSplash &&
      _onTop &&
      _wanted(context.read<MoveInCubit>().state);

  Future<void> _raise() async {
    if (!_ready) return;
    final books = await context.read<BookRepository>().booksWithStatus(
      BookStatus.values.toSet(),
    );
    if (!_ready || !mounted) return;
    _due = false;
    _open = true;
    await MoveInSheet.show(context, books);
    _open = false;
  }

  @override
  Widget build(BuildContext context) => BlocListener<MoveInCubit, MoveInState>(
    listenWhen: _begins,
    listener: (context, _) {
      if (_open) return;
      _due = true;
      unawaited(_raise());
    },
    child: widget.child,
  );
}
