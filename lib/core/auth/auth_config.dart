import 'package:book_shelved/core/auth/account.dart';
import 'package:flutter/foundation.dart';

class AuthConfig {
  const new({
    required this.api,
    required this.appleServiceId,
    required this.googleServerClientId,
    required this.googleIosClientId,
  });

  factory fromEnvironment() {
    const api = String.fromEnvironment('API_BASE_URL');
    const appleServiceId = String.fromEnvironment('APPLE_SERVICE_ID');
    const googleServerId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
    const googleIosId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
    return AuthConfig(
      api: apiFrom(api),
      appleServiceId: appleServiceId,
      googleServerClientId: googleServerId,
      googleIosClientId: googleIosId,
    );
  }

  static Uri? apiFrom(String url, {bool release = kReleaseMode}) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return null;
    return uri.isScheme('https') || (!release && uri.isScheme('http'))
        ? uri
        : null;
  }

  final Uri? api;
  final String appleServiceId;
  final String googleServerClientId;
  final String googleIosClientId;

  Set<SignInProvider> get providers => {
    if (api != null) ...{
      if (appleServiceId.isNotEmpty) SignInProvider.apple,
      if (googleServerClientId.isNotEmpty && googleIosClientId.isNotEmpty)
        SignInProvider.google,
    },
  };
}
