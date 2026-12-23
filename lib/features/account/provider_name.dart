import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/l10n/l10n.dart';

extension ProviderName on SignInProvider {
  String get label => switch (this) {
    SignInProvider.apple => 'Apple',
    SignInProvider.google => 'Google',
  };
}

extension AccountName on Account {
  String describe(AppLocalizations l10n) => providers.length > 1
      ? l10n.accountBothSignIns
      : l10n.accountSignedInWith(providers.first.label);
}
