import 'dart:convert';

import '../config/neon_auth_build_config.dart';
import 'neon_auth_bridge_stub.dart'
    if (dart.library.js_interop) 'neon_auth_bridge_web.dart'
    as bridge;

const _neonAuthBaseUrl = String.fromEnvironment(
  'NEON_AUTH_BASE_URL',
  defaultValue: NeonAuthBuildConfig.baseUrl,
);
const _googleEnabled = bool.fromEnvironment(
  'MATCARE_AUTH_GOOGLE_ENABLED',
  defaultValue: NeonAuthBuildConfig.googleEnabled,
);
const _appleEnabled = bool.fromEnvironment(
  'MATCARE_AUTH_APPLE_ENABLED',
  defaultValue: NeonAuthBuildConfig.appleEnabled,
);

class NeonAuthUser {
  const NeonAuthUser({required this.id, required this.email, this.name});

  final String id;
  final String email;
  final String? name;

  factory NeonAuthUser.fromJson(Map<String, dynamic> json) => NeonAuthUser(
    id: json['id'] as String,
    email: json['email'] as String,
    name: json['name'] as String?,
  );
}

/// Neon Managed Better Auth boundary used by the app's account screens.
class NeonAuthService {
  static bool get isSupported => bridge.isSupported;

  static bool get isAvailable =>
      _neonAuthBaseUrl.isNotEmpty && bridge.isSupported;
  static bool get isGoogleEnabled => _googleEnabled;
  static bool get isAppleEnabled => _appleEnabled;

  String get _baseUrl {
    final value = _neonAuthBaseUrl.trim();
    if (value.isEmpty) {
      throw StateError(
        'Neon Auth is not configured. Set NEON_AUTH_BASE_URL with '
        '--dart-define; do not pass the contents of .env.local to Flutter.',
      );
    }
    return value;
  }

  Future<NeonAuthUser> signUp({
    required String email,
    required String password,
    required String name,
  }) async =>
      _requiredUser(await bridge.signUp(_baseUrl, email, password, name));

  Future<NeonAuthUser> signIn({
    required String email,
    required String password,
  }) async => _requiredUser(await bridge.signIn(_baseUrl, email, password));

  Future<void> signInSocial({
    required String provider,
    required String callbackURL,
  }) => bridge.signInSocial(_baseUrl, provider, callbackURL);

  Future<NeonAuthUser?> currentUser() async {
    final decoded = jsonDecode(await bridge.currentUser(_baseUrl));
    if (decoded is! Map<String, dynamic> || decoded['user'] == null) {
      return null;
    }
    final user = decoded['user'];
    if (user is! Map<String, dynamic>) {
      throw const FormatException('Neon Auth returned an invalid user.');
    }
    return NeonAuthUser.fromJson(user);
  }

  Future<String?> accessToken() async {
    final decoded = jsonDecode(await bridge.accessToken(_baseUrl));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Neon Auth returned an invalid token response.',
      );
    }
    return decoded['token'] as String?;
  }

  Future<void> signOut() => bridge.signOut(_baseUrl);

  NeonAuthUser _requiredUser(String response) {
    final decoded = jsonDecode(response);
    if (decoded is! Map<String, dynamic> ||
        decoded['user'] is! Map<String, dynamic>) {
      throw const FormatException('Neon Auth returned an invalid user.');
    }
    return NeonAuthUser.fromJson(decoded['user'] as Map<String, dynamic>);
  }
}
