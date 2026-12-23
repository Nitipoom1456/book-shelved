import 'dart:async';

import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/auth/auth_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AccountTask { signIn, link, signOut, delete }

enum AccountOutcome {
  signedIn,
  signInFailed,
  linked,
  linkFailed,
  signInTaken,
  alreadyLinked,
  offline,
  deleted,
  deleteUnsure,
  sessionEnded,
}

class AccountState extends Equatable {
  const new({
    required this.providers,
    this.user,
    this.task,
    this.outcome,
    this.linking,
  });

  final Set<SignInProvider> providers;
  final Account? user;
  final AccountTask? task;
  final AccountOutcome? outcome;
  final SignInProvider? linking;

  bool get busy => task != null;

  bool get canSignIn => user == null && providers.isNotEmpty;

  Set<SignInProvider> get linkable => switch (user) {
    final user? => providers.difference(user.providers),
    null => const {},
  };

  @override
  List<Object?> get props => [providers, user, task, outcome, linking];
}

class AccountCubit extends Cubit<AccountState> {
  new(this._auth)
    : super(AccountState(providers: _auth.providers, user: _auth.user)) {
    _users = _auth
        .watchUser()
        .skip(1)
        .listen((_) => _show(state.task, state.outcome, state.linking));
  }

  final AuthRepository _auth;
  late final StreamSubscription<Account?> _users;

  Future<void> signIn(SignInProvider provider) =>
      _run(AccountTask.signIn, () async {
        try {
          return await _auth.signIn(provider) ? AccountOutcome.signedIn : null;
        } on ApiProblem catch (problem) {
          return problem.isUnreachable
              ? AccountOutcome.offline
              : AccountOutcome.signInFailed;
        } on Exception {
          return AccountOutcome.signInFailed;
        }
      });

  Future<void> link(SignInProvider provider) =>
      _run(AccountTask.link, linking: provider, () async {
        try {
          return await _auth.link(provider) ? AccountOutcome.linked : null;
        } on ApiProblem catch (problem) {
          if (problem.isUnreachable) return AccountOutcome.offline;
          return switch (problem.type) {
            ApiProblem.signInTaken => AccountOutcome.signInTaken,
            ApiProblem.alreadyLinked => AccountOutcome.alreadyLinked,
            _ => AccountOutcome.linkFailed,
          };
        } on Exception {
          return AccountOutcome.linkFailed;
        }
      });

  Future<void> signOut() => _run(AccountTask.signOut, () async {
    await _auth.signOut();
    return null;
  });

  Future<void> deleteAccount() => _run(AccountTask.delete, () async {
    try {
      await _auth.deleteAccount();
      return AccountOutcome.deleted;
    } on ApiProblem catch (problem) {
      if (problem.isUnreachable) return AccountOutcome.offline;
      return _auth.user == null
          ? AccountOutcome.sessionEnded
          : AccountOutcome.deleteUnsure;
    }
  });

  Future<void> _run(
    AccountTask task,
    Future<AccountOutcome?> Function() action, {
    SignInProvider? linking,
  }) async {
    if (state.busy) return;
    _show(task, null, linking);
    final outcome = await action();
    _show(null, outcome, linking);
  }

  void _show(
    AccountTask? task,
    AccountOutcome? outcome,
    SignInProvider? linking,
  ) {
    if (isClosed) return;
    emit(
      AccountState(
        providers: state.providers,
        user: _auth.user,
        task: task,
        outcome: outcome,
        linking: linking,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _users.cancel();
    await super.close();
  }
}
