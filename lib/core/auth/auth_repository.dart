import 'package:book_shelved/core/auth/account.dart';

abstract class AuthRepository {
  Set<SignInProvider> get providers;

  Account? get user;

  Stream<Account?> watchUser();

  Future<bool> signIn(SignInProvider provider);

  Future<bool> link(SignInProvider provider);

  Future<void> signOut();

  Future<void> deleteAccount();
}
