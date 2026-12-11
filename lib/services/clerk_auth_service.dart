import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../config/clerk_build_config.dart';
import 'clerk_auth_bridge_mobile.dart'
    if (dart.library.js_interop) 'clerk_auth_bridge_web.dart'
    as bridge;

const _publishableKey = String.fromEnvironment(
  'CLERK_PUBLISHABLE_KEY',
  defaultValue: kReleaseMode ? '' : ClerkBuildConfig.publishableKey,
);
const _googleEnabled = bool.fromEnvironment(
  'MATCARE_AUTH_GOOGLE_ENABLED',
  defaultValue: kReleaseMode ? false : ClerkBuildConfig.googleAuthEnabled,
);
const _appleEnabled = bool.fromEnvironment(
  'MATCARE_AUTH_APPLE_ENABLED',
  defaultValue: kReleaseMode ? false : ClerkBuildConfig.appleAuthEnabled,
);
const _accountCreationEnabled = bool.fromEnvironment(
  'MATCARE_ACCOUNT_CREATION_ENABLED',
  defaultValue: kReleaseMode ? false : ClerkBuildConfig.accountCreationEnabled,
);
const _accountDeletionEnabled = bool.fromEnvironment(
  'MATCARE_ACCOUNT_DELETION_ENABLED',
  defaultValue: kReleaseMode ? false : ClerkBuildConfig.accountDeletionEnabled,
);

class ClerkAuthUser {
  const ClerkAuthUser({
    required this.id,
    required this.email,
    this.name,
    this.firstName,
    this.lastName,
    this.imageUrl,
  });

  final String id;
  final String email;
  final String? name;
  final String? firstName;
  final String? lastName;
  final String? imageUrl;

  factory ClerkAuthUser.fromJson(Map<String, dynamic> json) => ClerkAuthUser(
    id: json['id'] as String,
    email: json['email'] as String? ?? '',
    name: json['name'] as String?,
    firstName: json['firstName'] as String?,
    lastName: json['lastName'] as String?,
    imageUrl: json['imageUrl'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'firstName': firstName,
    'lastName': lastName,
    'imageUrl': imageUrl,
  };
}

class ClerkAuthService {
  @visibleForTesting
  static bool? overrideIsSupported;

  @visibleForTesting
  static bool? overrideIsAvailable;

  static bool get isSupported => overrideIsSupported ?? bridge.isSupported;
  static bool get isAvailable =>
      overrideIsAvailable ??
      (_publishableKey.isNotEmpty &&
          (!kReleaseMode || _publishableKey.startsWith('pk_live_')) &&
          isSupported);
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
    final raw = await bridge.signUp(_key, email, password, name);
    final response = jsonDecode(raw);
    if (response is Map<String, dynamic> &&
        response['status'] == 'verification_pending') {
      throw const ClerkEmailVerificationPending();
    }
    return _requiredUser(raw);
  }

  Future<ClerkAuthUser> verifySignUp(String code) async =>
      _requiredUser(await bridge.verifySignUp(_key, code.trim()));

  Future<ClerkAuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final raw = await bridge.signIn(_key, email, password);
    final response = jsonDecode(raw);
    if (response is Map<String, dynamic> &&
        response['status'] == 'verification_pending') {
      throw ClerkSignInVerificationPending(
        response['safeIdentifier'] as String?,
      );
    }
    return _requiredUser(raw);
  }

  Future<ClerkAuthUser> verifySignIn(String code) async =>
      _requiredUser(await bridge.verifySignIn(_key, code.trim()));

  Future<void> resendSignInCode() async {
    if (!isAvailable) {
      throw StateError('Clerk is not configured for this build.');
    }
    await bridge.resendSignInCode(_key);
  }

  Future<void> requestPasswordReset(String email) async {
    if (!isAvailable) {
      throw StateError('Clerk is not configured for this build.');
    }
    await bridge.requestPasswordReset(_key, email.trim());
  }

  Future<ClerkAuthUser> completePasswordReset({
    required String code,
    required String newPassword,
  }) async => _requiredUser(
    await bridge.completePasswordReset(_key, code.trim(), newPassword),
  );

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
    if (!isAvailable) return null;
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

  Future<ClerkAuthUser> updateUserProfile({required String name}) async {
    if (!isAvailable) {
      throw StateError('Clerk is not configured for this build.');
    }
    final raw = await bridge.updateUserProfile(_key, name.trim());
    return _requiredUser(raw);
  }

  Future<void> openUserProfile() async {
    if (!isAvailable) return;
    await bridge.openUserProfile(_key);
  }

  Future<String?> accessToken() async {
    if (!isAvailable) return null;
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

class ClerkSignInVerificationPending implements Exception {
  const ClerkSignInVerificationPending([this.safeIdentifier]);
  final String? safeIdentifier;

  @override
  String toString() => safeIdentifier != null && safeIdentifier!.isNotEmpty
      ? 'A verification code was sent to $safeIdentifier to verify this device.'
      : 'A verification code was sent to your email to verify this device.';
}
