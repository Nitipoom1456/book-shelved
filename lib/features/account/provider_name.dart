import 'package:book_shelved/core/auth/account.dart';

extension ProviderName on SignInProvider {
  String get label => switch (this) {
    SignInProvider.apple => 'Apple',
    SignInProvider.google => 'Google',
  };
}
