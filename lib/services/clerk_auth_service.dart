import 'dart:convert';

import '../config/clerk_build_config.dart';
import 'clerk_auth_bridge_stub.dart'
    if (dart.library.js_interop) 'clerk_auth_bridge_web.dart'
    as bridge;

const _publishableKey = String.fromEnvironment(
  'CLERK_PUBLISHABLE_KEY',
  defaultValue: ClerkBuildConfig.publishableKey,
);
const _googleEnabled = bool.fromEnvironment(
  'MATCARE_AUTH_GOOGLE_ENABLED',
  defaultValue: false,
);
const _appleEnabled = bool.fromEnvironment(
  'MATCARE_AUTH_APPLE_ENABLED',
  defaultValue: false,
);
const _accountCreationEnabled = bool.fromEnvironment(
  'MATCARE_ACCOUNT_CREATION_ENABLED',
  defaultValue: false,
);
const _accountDeletionEnabled = bool.fromEnvironment(
  'MATCARE_ACCOUNT_DELETION_ENABLED',
  defaultValue: false,
);

class ClerkAuthUser {
  const ClerkAuthUser({required this.id, required this.email, this.name});
  final String id;
  final String email;
  final String? name;

  factory ClerkAuthUser.fromJson(Map<String, dynamic> json) => ClerkAuthUser(
    id: json['id'] as String,
    email: json['email'] as String? ?? '',
    name: json['name'] as String?,
  );
}

class ClerkAuthService {
  static bool get isSupported => bridge.isSupported;
  static bool get isAvailable =>
      _publishableKey.isNotEmpty && bridge.isSupported;
  static bool get isAccountDeletionEnabled =>
      isAvailable && _accountDeletionEnabled;
  static bool get isSignUpAvailable => isAvailable && _accountCreationEnabled;
  static bool get isGoogleEnabled => _googleEnabled && isAvailable;
  static bool get isAppleEnabled => _appleEnabled && isAvailable;

  String get _key {
    if (_publishableKey.trim().isEmpty) {
      throw StateError(
        'Clerk is not configured. Set CLERK_PUBLISHABLE_KEY with --dart-define.',
      );
    }
    return _publishableKey.trim();
  }

  Future<ClerkAuthUser> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    if (!isSignUpAvailable) {
      throw StateError('Account creation is disabled for this build.');
    }
    final response = jsonDecode(
      await bridge.signUp(_key, email, password, name),
    );
    if (response is Map<String, dynamic> &&
        response['status'] == 'verification_pending') {
      throw const ClerkEmailVerificationPending();
    }
    return _requiredUser(jsonEncode(response));
  }

  Future<ClerkAuthUser> verifySignUp(String code) async =>
      _requiredUser(await bridge.verifySignUp(_key, code.trim()));

  Future<ClerkAuthUser> signIn({
    required String email,
    required String password,
  }) async => _requiredUser(await bridge.signIn(_key, email, password));

  Future<void> signInSocial({
    required String provider,
    required String callbackURL,
  }) async {
    if (!isAvailable) {
      throw StateError('Clerk is not configured for this build.');
    }
    if ((provider == 'google' && !isGoogleEnabled) ||
        (provider == 'apple' && !isAppleEnabled) ||
        (provider != 'google' && provider != 'apple')) {
      throw StateError('This social sign-in provider is disabled.');
    }
    await bridge.signInSocial(_key, provider, callbackURL);
  }

  Future<ClerkAuthUser?> currentUser() async {
    final decoded = jsonDecode(await bridge.currentUser(_key));
    if (decoded is! Map<String, dynamic> || decoded['user'] == null) {
      return null;
    }
    final user = decoded['user'];
    if (user is! Map<String, dynamic>) {
      throw const FormatException('Clerk returned an invalid user.');
    }
    return ClerkAuthUser.fromJson(user);
  }

  Future<String?> accessToken() async {
    final decoded = jsonDecode(await bridge.accessToken(_key));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Clerk returned an invalid token response.');
    }
    return decoded['token'] as String?;
  }

  Future<void> signOut() => bridge.signOut(_key);

  Future<void> deleteAccount() async {
    if (!isAccountDeletionEnabled) {
      throw StateError('Account deletion is not enabled for this build.');
    }
    await bridge.deleteAccount(_key);
  }

  ClerkAuthUser _requiredUser(String response) {
    final decoded = jsonDecode(response);
    if (decoded is! Map<String, dynamic> ||
        decoded['user'] is! Map<String, dynamic>) {
      throw const FormatException('Clerk returned an invalid user.');
    }
    return ClerkAuthUser.fromJson(decoded['user'] as Map<String, dynamic>);
  }
}

class ClerkEmailVerificationPending implements Exception {
  const ClerkEmailVerificationPending();
  @override
  String toString() => 'A verification code was sent to your email.';
}
