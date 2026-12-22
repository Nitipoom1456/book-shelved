import 'dart:convert';

import 'package:book_shelved/core/api/generated/models/apple_sign_in.dart';
import 'package:book_shelved/core/api/generated/models/google_sign_in.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/auth/auth_config.dart';
import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart' as gsi;
import 'package:sign_in_with_apple/sign_in_with_apple.dart' as siwa;

abstract interface class SignInPlugins {
  Future<AppleSignIn?> apple();

  Future<GoogleSignIn?> google();

  Future<void> forget();
}

final class DeviceSignInPlugins implements SignInPlugins {
  new(this._config);

  final AuthConfig _config;
  final String _googleNonce = siwa.generateNonce();
  Future<void>? _googleReady;

  @override
  Future<AppleSignIn?> apple() async {
    final nonce = siwa.generateNonce();
    try {
      final credential = await siwa.SignInWithApple.getAppleIDCredential(
        scopes: const <siwa.AppleIDAuthorizationScopes>[],
        nonce: nonceHash(nonce),
        webAuthenticationOptions: siwa.WebAuthenticationOptions(
          clientId: _config.appleServiceId,
          redirectUri: _config.api!.resolve('/v1/auth/apple/callback'),
        ),
      );
      return AppleSignIn(
        idToken: _present(credential.identityToken),
        authorizationCode: credential.authorizationCode,
        nonce: nonce,
      );
    } on siwa.SignInWithAppleAuthorizationException catch (error) {
      if (error.code == siwa.AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<GoogleSignIn?> google() async {
    await _prepareGoogle();
    try {
      final account = await gsi.GoogleSignIn.instance.authenticate();
      return GoogleSignIn(
        idToken: _present(account.authentication.idToken),
        nonce: _googleNonce,
      );
    } on gsi.GoogleSignInException catch (error) {
      if (error.code == gsi.GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> forget() async {
    if (!_config.providers.contains(SignInProvider.google)) return;
    await _prepareGoogle();
    await gsi.GoogleSignIn.instance.signOut();
  }

  Future<void> _prepareGoogle() =>
      _googleReady ??= gsi.GoogleSignIn.instance.initialize(
        clientId: _config.googleIosClientId,
        serverClientId: _config.googleServerClientId,
        nonce: nonceHash(_googleNonce),
      );

  static String nonceHash(String nonce) =>
      '${sha256.convert(utf8.encode(nonce))}';

  static String _present(String? idToken) =>
      idToken ?? (throw const FormatException('No ID token'));
}
