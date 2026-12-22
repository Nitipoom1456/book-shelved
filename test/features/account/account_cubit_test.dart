import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/features/account/account_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

const _account = Account(id: 'u1', provider: SignInProvider.google);

Matcher _shows({AccountTask? task, AccountOutcome? outcome, Object? user}) =>
    isA<AccountState>()
        .having((s) => s.task, 'task', task)
        .having((s) => s.outcome, 'outcome', outcome)
        .having((s) => s.user, 'user', user);

void main() {
  late FakeAuth auth;

  setUp(() => auth = FakeAuth()..providers = SignInProvider.values.toSet());

  blocTest<AccountCubit, AccountState>(
    'signs in once however often it is asked',
    build: () => AccountCubit(auth),
    act: (cubit) => Future.wait([
      cubit.signIn(SignInProvider.google),
      cubit.signIn(SignInProvider.google),
    ]),
    verify: (cubit) {
      expect(auth.signIns, [SignInProvider.google]);
      expect(cubit.state.outcome, AccountOutcome.signedIn);
      expect(cubit.state.user, _account);
      expect(cubit.state.canSignIn, isFalse);
    },
  );

  for (final (error, outcome) in [
    (const ApiProblem(status: ApiProblem.unreachable), AccountOutcome.offline),
    (const ApiProblem(status: 502), AccountOutcome.signInFailed),
    (const FormatException(), AccountOutcome.signInFailed),
  ]) {
    blocTest<AccountCubit, AccountState>(
      'a sign-in that throws $error ends as ${outcome.name}',
      setUp: () => auth.error = error,
      build: () => AccountCubit(auth),
      act: (cubit) => cubit.signIn(SignInProvider.apple),
      expect: () => [
        _shows(task: AccountTask.signIn),
        _shows(outcome: outcome),
      ],
    );
  }

  blocTest<AccountCubit, AccountState>(
    'signs out',
    setUp: () => auth.user = _account,
    build: () => AccountCubit(auth),
    act: (cubit) => cubit.signOut(),
    verify: (cubit) => expect(cubit.state, _shows()),
  );

  blocTest<AccountCubit, AccountState>(
    'deletes the account',
    setUp: () => auth.user = _account,
    build: () => AccountCubit(auth),
    act: (cubit) => cubit.deleteAccount(),
    verify: (cubit) =>
        expect(cubit.state, _shows(outcome: AccountOutcome.deleted)),
  );

  for (final (status, outcome) in [
    (ApiProblem.unreachable, AccountOutcome.offline),
    (500, AccountOutcome.deleteUnsure),
  ]) {
    blocTest<AccountCubit, AccountState>(
      'a deletion that ends in $status stays signed in',
      setUp: () => auth
        ..user = _account
        ..error = ApiProblem(status: status),
      build: () => AccountCubit(auth),
      act: (cubit) => cubit.deleteAccount(),
      verify: (cubit) =>
          expect(cubit.state, _shows(outcome: outcome, user: _account)),
    );
  }

  blocTest<AccountCubit, AccountState>(
    'a session that ended during the deletion does not claim it worked',
    setUp: () => auth.error = const ApiProblem(status: 401),
    build: () => AccountCubit(auth),
    act: (cubit) => cubit.deleteAccount(),
    verify: (cubit) =>
        expect(cubit.state, _shows(outcome: AccountOutcome.sessionEnded)),
  );
}
