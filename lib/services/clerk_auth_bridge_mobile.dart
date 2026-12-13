import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

bool get isSupported => ClerkMobileAuthClient.isSupported;

class ClerkMobileAuthClient {
  ClerkMobileAuthClient({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  static bool isSupported = true;

  static final ClerkMobileAuthClient instance = ClerkMobileAuthClient();

  static http.Client? _testClient;
  static void setTestClient(http.Client? client) {
    _testClient = client;
  }

  final http.Client _httpClient;

  static const String _keyClientToken = 'clerk_mobile_client_token';
  static const String _keyActiveSessionId = 'clerk_mobile_active_session_id';
  static const String _keySessionToken = 'clerk_mobile_session_token';
  static const String _keyCachedUser = 'clerk_mobile_cached_user';
  static const String _keyPendingSignUpId = 'clerk_mobile_pending_sign_up_id';
  static const String _keyPendingSignInId = 'clerk_mobile_pending_sign_in_id';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: false,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
      synchronizable: false,
    ),
  );

  final Map<String, String> _memoryCache = {};
  bool _storageInitialized = false;
  // Completer guards concurrent callers – only one initialization runs.
  Future<void>? _storageInitFuture;

  Future<void> _ensureStorageInitialized() {
    _storageInitFuture ??= _doInitStorage();
    return _storageInitFuture!;
  }

  Future<void> _doInitStorage() async {
    if (_storageInitialized) return;
    _storageInitialized = true;
    for (final key in [
      _keyClientToken,
      _keyActiveSessionId,
      _keySessionToken,
      _keyCachedUser,
      _keyPendingSignUpId,
      _keyPendingSignInId,
    ]) {
      final value = await _readSecure(key);
      if (value != null && value.isNotEmpty) {
        _memoryCache[key] = value;
      }
    }
  }

  Future<String?> _readSecure(String key) async {
    try {
      final val = await _secureStorage.read(key: key);
      if (val != null) return val;
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      return _memoryCache[key];
    }
  }

  Future<void> _writeSecure(String key, String? value) async {
    if (value == null) {
      _memoryCache.remove(key);
      try {
        await _secureStorage.delete(key: key);
      } catch (_) {}
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(key);
      } catch (_) {}
    } else {
      _memoryCache[key] = value;
      try {
        await _secureStorage.write(key: key, value: value);
      } catch (_) {}
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(key, value);
      } catch (_) {}
    }
  }

  String deriveFrontendApiUrl(String publishableKey) {
    final trimmed = publishableKey.trim();
    final parts = trimmed.split('_');
    if (parts.length >= 3) {
      var rawBase64 = parts.sublist(2).join('_');
      while (rawBase64.length % 4 != 0) {
        rawBase64 += '=';
      }
      try {
        final decoded = utf8.decode(base64Decode(rawBase64));
        final domain = decoded.endsWith('\$')
            ? decoded.substring(0, decoded.length - 1)
            : decoded;
        if (domain.isNotEmpty) {
          return 'https://$domain/v1';
        }
      } catch (_) {}
    }
    return 'https://evolved-mule-466.clerk.accounts.dev/v1';
  }

  Future<http.Response> _request({
    required String method,
    required String path,
    required String key,
    Map<String, String>? body,
    Map<String, String>? queryParameters,
  }) async {
    await _ensureStorageInitialized();

    final baseUrl = deriveFrontendApiUrl(key);
    final query = <String, String>{
      '_is_native': 'true',
      ...?queryParameters,
    };

    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: query,
    );

    final clientToken = _memoryCache[_keyClientToken];
    final headers = <String, String>{
      'User-Agent': 'MatCareMobile/1.0',
      'Accept': 'application/json',
      'Content-Type': 'application/x-www-form-urlencoded',
      if (clientToken != null && clientToken.isNotEmpty)
        'Authorization': clientToken
      else
        'Authorization': 'Bearer ${key.trim()}',
    };

    final client = _testClient ?? _httpClient;
    http.Response response;
    final timeout = const Duration(seconds: 25);
    try {
      switch (method.toUpperCase()) {
        case 'GET':
          response = await client.get(uri, headers: headers).timeout(timeout);
          break;
        case 'POST':
          response = await client
              .post(uri, headers: headers, body: body ?? {})
              .timeout(timeout);
          break;
        case 'PATCH':
          response = await client
              .patch(uri, headers: headers, body: body ?? {})
              .timeout(timeout);
          break;
        case 'DELETE':
          response = await client
              .delete(uri, headers: headers, body: body)
              .timeout(timeout);
          break;
        default:
          throw UnsupportedError('HTTP method $method not supported.');
      }
    } catch (e) {
      if (e is StateError || e is FormatException || e is http.ClientException) {
        rethrow;
      }
      throw StateError('Unable to connect to authentication service. Please check your internet connection.');
    }

    // Capture rotating authorization token or Clerk-Db-Jwt header from Clerk
    final authHeader = response.headers['authorization'] ??
        response.headers['Authorization'] ??
        response.headers['clerk-db-jwt'] ??
        response.headers['Clerk-Db-Jwt'];
    if (authHeader != null && authHeader.trim().isNotEmpty) {
      await _writeSecure(_keyClientToken, authHeader.trim());
    }

    return response;
  }

  String _extractErrorMessage(dynamic decoded, [String fallback = 'An unexpected authentication error occurred. Please try again.']) {
    if (decoded is! Map<String, dynamic>) return fallback;
    if (decoded['errors'] is List) {
      final errors = decoded['errors'] as List;
      final messages = <String>[];
      for (final err in errors) {
        if (err is Map<String, dynamic>) {
          final longMsg = err['long_message'] ?? err['longMessage'];
          final msg = err['message'];
          if (longMsg is String && longMsg.trim().isNotEmpty) {
            messages.add(longMsg.trim());
          } else if (msg is String && msg.trim().isNotEmpty) {
            messages.add(msg.trim());
          }
        } else if (err is String && err.trim().isNotEmpty) {
          messages.add(err.trim());
        }
      }
      if (messages.isNotEmpty) {
        return messages.join(' ');
      }
    }
    if (decoded['message'] is String && (decoded['message'] as String).trim().isNotEmpty) {
      return (decoded['message'] as String).trim();
    }
    return fallback;
  }

  Map<String, dynamic>? _extractUser(Map<String, dynamic>? userJson) {
    if (userJson == null) return null;
    final id = userJson['id'] as String? ?? '';
    final firstName = userJson['first_name'] as String? ?? userJson['firstName'] as String?;
    final lastName = userJson['last_name'] as String? ?? userJson['lastName'] as String?;
    final imageUrl = userJson['image_url'] as String? ?? userJson['imageUrl'] as String?;

    String email = userJson['email'] as String? ?? '';
    if (email.isEmpty && userJson['email_addresses'] is List) {
      final list = userJson['email_addresses'] as List;
      final primaryId = userJson['primary_email_address_id'];
      Map<String, dynamic>? primary;
      for (final item in list) {
        if (item is Map<String, dynamic> && item['id'] == primaryId) {
          primary = item;
          break;
        }
      }
      primary ??= (list.isNotEmpty && list.first is Map<String, dynamic>)
          ? list.first as Map<String, dynamic>
          : null;
      email = primary?['email_address'] as String? ?? '';
    }

    final fullName = [firstName, lastName]
        .where((s) => s != null && s.trim().isNotEmpty)
        .join(' ')
        .trim();
    final name = fullName.isNotEmpty ? fullName : (userJson['name'] as String?);

    return {
      'id': id,
      'email': email,
      'name': name,
      'firstName': firstName,
      'lastName': lastName,
      'imageUrl': imageUrl,
    };
  }

  Future<void> _activateSession(String key, String sessionId, [Map<String, dynamic>? userJson]) async {
    await _writeSecure(_keyActiveSessionId, sessionId);

    Map<String, dynamic>? formattedUser = _extractUser(userJson);

    // Fetch fresh session token
    try {
      final tokenRes = await _request(
        method: 'POST',
        path: '/client/sessions/$sessionId/tokens',
        key: key,
        body: {'template': 'matcare-api'},
      );
      if (tokenRes.statusCode == 200) {
        final decodedToken = jsonDecode(tokenRes.body);
        final jwt = decodedToken['jwt'] as String?;
        if (jwt != null) {
          await _writeSecure(_keySessionToken, jwt);
        }
      } else {
        // Fall back to default token template if matcare-api template is not created in Clerk
        final fallbackTokenRes = await _request(
          method: 'POST',
          path: '/client/sessions/$sessionId/tokens',
          key: key,
          body: {},
        );
        if (fallbackTokenRes.statusCode == 200) {
          final decodedToken = jsonDecode(fallbackTokenRes.body);
          final jwt = decodedToken['jwt'] as String?;
          if (jwt != null) {
            await _writeSecure(_keySessionToken, jwt);
          }
        }
      }
    } catch (_) {}

    // If user was not directly provided, query client to find session's user
    if (formattedUser == null || formattedUser['id'] == '') {
      try {
        final clientRes = await _request(
          method: 'GET',
          path: '/client',
          key: key,
        );
        if (clientRes.statusCode == 200) {
          final decoded = jsonDecode(clientRes.body);
          final client = decoded['response'] ?? decoded['client'];
          if (client is Map<String, dynamic> && client['sessions'] is List) {
            final sessions = client['sessions'] as List;
            for (final s in sessions) {
              if (s is Map<String, dynamic> && s['id'] == sessionId) {
                formattedUser = _extractUser(s['user'] as Map<String, dynamic>?);
                break;
              }
            }
          }
        }
      } catch (_) {}
    }

    if (formattedUser != null) {
      await _writeSecure(_keyCachedUser, jsonEncode(formattedUser));
    }
  }

  Future<String> signUp(String key, String email, String password, String name) async {
    final parts = name.trim().split(RegExp(r'\s+'));
    final firstName = parts.isNotEmpty ? parts.first : '';
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    final body = <String, String>{
      'email_address': email.trim(),
      'password': password,
      if (firstName.isNotEmpty) 'first_name': firstName,
      if (lastName.isNotEmpty) 'last_name': lastName,
    };

    final res = await _request(
      method: 'POST',
      path: '/client/sign_ups',
      key: key,
      body: body,
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded));
    }

    final resp = decoded['response'] ?? decoded;
    final status = resp['status'] as String?;
    final signUpId = resp['id'] as String?;
    if (signUpId != null) {
      await _writeSecure(_keyPendingSignUpId, signUpId);
    }

    if (status == 'complete') {
      final sessionId = resp['created_session_id'] as String?;
      if (sessionId != null) {
        await _activateSession(key, sessionId, resp['user'] as Map<String, dynamic>?);
      }
      final user = _memoryCache[_keyCachedUser];
      return jsonEncode({
        'status': 'complete',
        'user': user != null ? jsonDecode(user) : null,
      });
    }

    // Prepare email verification if unverified
    final unverified = resp['unverified_fields'];
    if (unverified is List && unverified.contains('email_address') && signUpId != null) {
      try {
        await _request(
          method: 'POST',
          path: '/client/sign_ups/$signUpId/prepare_verification',
          key: key,
          body: {'strategy': 'email_code'},
        );
      } catch (_) {}
      return jsonEncode({'status': 'verification_pending'});
    }

    if (status == 'missing_requirements' && signUpId != null) {
      try {
        await _request(
          method: 'POST',
          path: '/client/sign_ups/$signUpId/prepare_verification',
          key: key,
          body: {'strategy': 'email_code'},
        );
      } catch (_) {}
      return jsonEncode({'status': 'verification_pending'});
    }

    return jsonEncode({'status': 'verification_pending'});
  }

  Future<String> verifySignUp(String key, String code) async {
    await _ensureStorageInitialized();
    final signUpId = _memoryCache[_keyPendingSignUpId];
    if (signUpId == null || signUpId.isEmpty) {
      throw StateError('No pending sign-up attempt found. Please try registering again.');
    }

    final res = await _request(
      method: 'POST',
      path: '/client/sign_ups/$signUpId/attempt_verification',
      key: key,
      body: {
        'strategy': 'email_code',
        'code': code.trim(),
      },
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded, 'Verification failed. Please check the code.'));
    }

    final resp = decoded['response'] ?? decoded;
    if (resp['status'] == 'complete') {
      final sessionId = resp['created_session_id'] as String?;
      if (sessionId != null) {
        await _activateSession(key, sessionId, resp['user'] as Map<String, dynamic>?);
      }
      await _writeSecure(_keyPendingSignUpId, null);
      final user = _memoryCache[_keyCachedUser];
      return jsonEncode({
        'status': 'complete',
        'user': user != null ? jsonDecode(user) : null,
      });
    }

    throw StateError('Email verification could not be completed. Please check your code.');
  }

  Future<String> signIn(String key, String email, String password) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) throw StateError('Please enter your email address.');
    if (password.isEmpty) throw StateError('Please enter your password.');

    final res = await _request(
      method: 'POST',
      path: '/client/sign_ins',
      key: key,
      body: {'identifier': cleanEmail},
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      // Check if identifier is already signed in
      if (decoded is Map<String, dynamic> && decoded['errors'] is List) {
        final firstErr = (decoded['errors'] as List).firstOrNull;
        if (firstErr is Map<String, dynamic> &&
            firstErr['code'] == 'identifier_already_signed_in' &&
            firstErr['meta']?['session_id'] != null) {
          final existingSessionId = firstErr['meta']['session_id'] as String;
          await _activateSession(key, existingSessionId);
          final user = _memoryCache[_keyCachedUser];
          return jsonEncode({
            'status': 'complete',
            'user': user != null ? jsonDecode(user) : null,
          });
        }
      }
      throw StateError(_extractErrorMessage(decoded, 'Incorrect email or password.'));
    }

    final resp = decoded['response'] ?? decoded;
    final signInId = resp['id'] as String?;
    if (signInId != null) {
      await _writeSecure(_keyPendingSignInId, signInId);
    }

    var status = resp['status'] as String?;
    if (status == 'needs_first_factor' && signInId != null) {
      final factorRes = await _request(
        method: 'POST',
        path: '/client/sign_ins/$signInId/attempt_first_factor',
        key: key,
        body: {
          'strategy': 'password',
          'password': password,
        },
      );

      final factorDecoded = jsonDecode(factorRes.body);
      if (factorRes.statusCode >= 400 || (factorDecoded is Map<String, dynamic> && factorDecoded['errors'] != null)) {
        throw StateError(_extractErrorMessage(factorDecoded, 'Incorrect email or password.'));
      }

      final factorResp = factorDecoded['response'] ?? factorDecoded;
      status = factorResp['status'] as String?;

      if (status == 'complete') {
        final sessionId = factorResp['created_session_id'] as String?;
        if (sessionId != null) {
          await _activateSession(key, sessionId, factorResp['user'] as Map<String, dynamic>?);
        }
        await _writeSecure(_keyPendingSignInId, null);
        final user = _memoryCache[_keyCachedUser];
        return jsonEncode({
          'status': 'complete',
          'user': user != null ? jsonDecode(user) : null,
        });
      }

      if (status == 'needs_second_factor' || status == 'needs_client_trust') {
        try {
          await _request(
            method: 'POST',
            path: '/client/sign_ins/$signInId/prepare_second_factor',
            key: key,
            body: {'strategy': 'email_code'},
          );
        } catch (_) {}

        return jsonEncode({
          'status': 'verification_pending',
          'strategy': 'email_code',
          'safeIdentifier': cleanEmail,
        });
      }
    }

    if (status == 'complete') {
      final sessionId = resp['created_session_id'] as String?;
      if (sessionId != null) {
        await _activateSession(key, sessionId, resp['user'] as Map<String, dynamic>?);
      }
      await _writeSecure(_keyPendingSignInId, null);
      final user = _memoryCache[_keyCachedUser];
      return jsonEncode({
        'status': 'complete',
        'user': user != null ? jsonDecode(user) : null,
      });
    }

    if (status == 'needs_second_factor' || status == 'needs_client_trust') {
      if (signInId != null) {
        try {
          await _request(
            method: 'POST',
            path: '/client/sign_ins/$signInId/prepare_second_factor',
            key: key,
            body: {'strategy': 'email_code'},
          );
        } catch (_) {}
      }
      return jsonEncode({
        'status': 'verification_pending',
        'strategy': 'email_code',
        'safeIdentifier': cleanEmail,
      });
    }

    throw StateError('Authentication could not be completed. Please check your credentials.');
  }

  Future<String> verifySignIn(String key, String code) async {
    await _ensureStorageInitialized();
    final signInId = _memoryCache[_keyPendingSignInId];
    if (signInId == null || signInId.isEmpty) {
      throw StateError('No active sign-in flow found. Please sign in again.');
    }

    final res = await _request(
      method: 'POST',
      path: '/client/sign_ins/$signInId/attempt_second_factor',
      key: key,
      body: {
        'strategy': 'email_code',
        'code': code.trim(),
      },
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded, 'Incorrect verification code. Please check your email and try again.'));
    }

    final resp = decoded['response'] ?? decoded;
    if (resp['status'] == 'complete') {
      final sessionId = resp['created_session_id'] as String?;
      if (sessionId != null) {
        await _activateSession(key, sessionId, resp['user'] as Map<String, dynamic>?);
      }
      await _writeSecure(_keyPendingSignInId, null);
      final user = _memoryCache[_keyCachedUser];
      return jsonEncode({
        'status': 'complete',
        'user': user != null ? jsonDecode(user) : null,
      });
    }

    throw StateError('Verification could not be completed. Please check the code.');
  }

  Future<void> resendSignInCode(String key) async {
    await _ensureStorageInitialized();
    final signInId = _memoryCache[_keyPendingSignInId];
    if (signInId == null || signInId.isEmpty) {
      throw StateError('No active sign-in flow found. Please sign in again.');
    }

    final res = await _request(
      method: 'POST',
      path: '/client/sign_ins/$signInId/prepare_second_factor',
      key: key,
      body: {'strategy': 'email_code'},
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded, 'Failed to resend verification code.'));
    }
  }

  Future<String> requestPasswordReset(String key, String email) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) throw StateError('Please enter a valid email address.');

    final res = await _request(
      method: 'POST',
      path: '/client/sign_ins',
      key: key,
      body: {'identifier': cleanEmail},
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded, 'Could not initiate password reset.'));
    }

    final resp = decoded['response'] ?? decoded;
    final signInId = resp['id'] as String?;
    if (signInId == null) {
      throw StateError('Unable to start password reset. Please try again.');
    }
    await _writeSecure(_keyPendingSignInId, signInId);

    // Look for reset_password_email_code factor
    String? emailAddressId;
    final firstFactors = resp['supported_first_factors'];
    if (firstFactors is List) {
      for (final f in firstFactors) {
        if (f is Map<String, dynamic> && f['strategy'] == 'reset_password_email_code') {
          emailAddressId = f['email_address_id'] as String?;
          break;
        }
      }
    }

    final prepRes = await _request(
      method: 'POST',
      path: '/client/sign_ins/$signInId/prepare_first_factor',
      key: key,
      body: {
        'strategy': 'reset_password_email_code',
        'email_address_id': ?emailAddressId,
      },
    );

    final prepDecoded = jsonDecode(prepRes.body);
    if (prepRes.statusCode >= 400 || (prepDecoded is Map<String, dynamic> && prepDecoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(prepDecoded, 'Password reset is not enabled for this account.'));
    }

    return jsonEncode({'status': 'reset_pending'});
  }

  Future<String> completePasswordReset(String key, String code, String newPassword) async {
    await _ensureStorageInitialized();
    final signInId = _memoryCache[_keyPendingSignInId];
    if (signInId == null || signInId.isEmpty) {
      throw StateError('No active password reset flow found. Please request a new code.');
    }

    final res = await _request(
      method: 'POST',
      path: '/client/sign_ins/$signInId/attempt_first_factor',
      key: key,
      body: {
        'strategy': 'reset_password_email_code',
        'code': code.trim(),
        'password': newPassword,
      },
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded, 'Password reset could not be completed.'));
    }

    final resp = decoded['response'] ?? decoded;
    if (resp['status'] == 'complete') {
      final sessionId = resp['created_session_id'] as String?;
      if (sessionId != null) {
        await _activateSession(key, sessionId, resp['user'] as Map<String, dynamic>?);
      }
      await _writeSecure(_keyPendingSignInId, null);
      final user = _memoryCache[_keyCachedUser];
      return jsonEncode({
        'status': 'complete',
        'user': user != null ? jsonDecode(user) : null,
      });
    }

    throw StateError('Password reset could not be completed.');
  }

  Future<void> signInSocial(String key, String provider, String callbackURL) async {
    final targetUrl = callbackURL.isNotEmpty ? callbackURL : 'matcare://oauth-callback';
    final res = await _request(
      method: 'POST',
      path: '/client/sign_ins',
      key: key,
      body: {
        'strategy': 'oauth_$provider',
        'redirect_url': targetUrl,
      },
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded, 'This social sign-in provider is disabled.'));
    }

    final resp = decoded['response'] ?? decoded;
    final verification = resp['first_factor_verification'];
    final redirectUrl = verification?['external_verification_redirect_url'] as String?;

    if (redirectUrl != null && redirectUrl.isNotEmpty) {
      final uri = Uri.parse(redirectUrl);
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        throw StateError('Could not launch browser for social sign-in: $e');
      }
    } else {
      throw StateError('Social sign-in URL was not provided by authentication service.');
    }
  }

  Future<String> currentUser(String key) async {
    await _ensureStorageInitialized();
    final cached = _memoryCache[_keyCachedUser];
    final activeSessionId = _memoryCache[_keyActiveSessionId];

    if (activeSessionId == null || activeSessionId.isEmpty) {
      return jsonEncode({'user': null});
    }

    // Always check the active session with Clerk. A cached user is only an
    // offline fallback; otherwise expired or revoked sessions look signed in.
    try {
      final res = await _request(
        method: 'GET',
        path: '/client',
        key: key,
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final client = decoded['response'] ?? decoded['client'];
        if (client is Map<String, dynamic> && client['sessions'] is List) {
          final sessions = client['sessions'] as List;
          for (final s in sessions) {
            if (s is Map<String, dynamic> && s['id'] == activeSessionId && s['status'] == 'active') {
              final formatted = _extractUser(s['user'] as Map<String, dynamic>?);
              if (formatted != null) {
                await _writeSecure(_keyCachedUser, jsonEncode(formatted));
                return jsonEncode({'user': formatted});
              }
            }
          }
          await _writeSecure(_keyActiveSessionId, null);
          await _writeSecure(_keySessionToken, null);
          await _writeSecure(_keyCachedUser, null);
          return jsonEncode({'user': null});
        }
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        await _writeSecure(_keyActiveSessionId, null);
        await _writeSecure(_keySessionToken, null);
        await _writeSecure(_keyCachedUser, null);
        return jsonEncode({'user': null});
      }
    } catch (_) {
      // In case of offline, return cached user if we had one
      if (cached != null) {
        try {
          return jsonEncode({'user': jsonDecode(cached)});
        } catch (_) {}
      }
    }

    // Temporary server errors and unexpected response shapes are not proof
    // that the user's session ended.
    if (cached != null) {
      try {
        return jsonEncode({'user': jsonDecode(cached)});
      } catch (_) {}
    }

    return jsonEncode({'user': null});
  }

  Future<String> updateUserProfile(String key, String name) async {
    await _ensureStorageInitialized();
    final parts = name.trim().split(RegExp(r'\s+'));
    final firstName = parts.isNotEmpty ? parts.first : '';
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    final res = await _request(
      method: 'PATCH',
      path: '/me',
      key: key,
      body: {
        'first_name': firstName,
        'last_name': lastName,
      },
    );

    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || (decoded is Map<String, dynamic> && decoded['errors'] != null)) {
      throw StateError(_extractErrorMessage(decoded, 'Could not update user profile.'));
    }

    final resp = decoded['response'] ?? decoded;
    final formatted = _extractUser(resp is Map<String, dynamic> ? resp : null);
    if (formatted != null) {
      await _writeSecure(_keyCachedUser, jsonEncode(formatted));
      return jsonEncode({'user': formatted});
    }

    return jsonEncode({'user': null});
  }

  Future<void> openUserProfile(String key) async {
    final baseUrl = deriveFrontendApiUrl(key);
    final portalDomain = baseUrl.replaceFirst('https://', '').replaceFirst('/v1', '');
    // In Clerk accounts domain: evolved-mule-466.clerk.accounts.dev -> evolved-mule-466.accounts.dev/user
    final cleanDomain = portalDomain.replaceFirst('.clerk.accounts.dev', '.accounts.dev');
    final uri = Uri.parse('https://$cleanDomain/user');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      throw StateError('Could not open user profile browser: $e');
    }
  }

  Future<String> accessToken(String key) async {
    await _ensureStorageInitialized();
    final sessionId = _memoryCache[_keyActiveSessionId];
    if (sessionId == null || sessionId.isEmpty) {
      return jsonEncode({'token': null});
    }

    // Try fetching a fresh JWT token with matcare-api template
    try {
      final res = await _request(
        method: 'POST',
        path: '/client/sessions/$sessionId/tokens',
        key: key,
        body: {'template': 'matcare-api'},
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final jwt = decoded['jwt'] as String?;
        if (jwt != null && jwt.isNotEmpty) {
          await _writeSecure(_keySessionToken, jwt);
          return jsonEncode({'token': jwt});
        }
      }
    } catch (_) {}

    // Fall back to stored session token or default session token
    final cachedToken = _memoryCache[_keySessionToken];
    if (cachedToken != null && cachedToken.isNotEmpty) {
      return jsonEncode({'token': cachedToken});
    }

    try {
      final res = await _request(
        method: 'POST',
        path: '/client/sessions/$sessionId/tokens',
        key: key,
        body: {},
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final jwt = decoded['jwt'] as String?;
        if (jwt != null && jwt.isNotEmpty) {
          await _writeSecure(_keySessionToken, jwt);
          return jsonEncode({'token': jwt});
        }
      }
    } catch (_) {}

    return jsonEncode({'token': null});
  }

  Future<void> signOut(String key) async {
    await _ensureStorageInitialized();
    final sessionId = _memoryCache[_keyActiveSessionId];
    if (sessionId != null && sessionId.isNotEmpty) {
      try {
        await _request(
          method: 'POST',
          path: '/client/sessions/$sessionId/remove',
          key: key,
        );
      } catch (_) {}
    }

    await _writeSecure(_keyActiveSessionId, null);
    await _writeSecure(_keySessionToken, null);
    await _writeSecure(_keyCachedUser, null);
    await _writeSecure(_keyPendingSignInId, null);
    await _writeSecure(_keyPendingSignUpId, null);
    await _writeSecure(_keyClientToken, null);
  }

  Future<void> deleteAccount(String key) async {
    await _ensureStorageInitialized();
    try {
      final res = await _request(
        method: 'DELETE',
        path: '/me',
        key: key,
      );
      if (res.statusCode >= 400) {
        final decoded = jsonDecode(res.body);
        throw StateError(_extractErrorMessage(decoded, 'Could not delete account.'));
      }
    } finally {
      await signOut(key);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bridge functions matching ClerkAuthService expectations
// ─────────────────────────────────────────────────────────────────────────────

Future<String> signUp(String key, String email, String password, String name) =>
    ClerkMobileAuthClient.instance.signUp(key, email, password, name);

Future<String> verifySignUp(String key, String code) =>
    ClerkMobileAuthClient.instance.verifySignUp(key, code);

Future<String> signIn(String key, String email, String password) =>
    ClerkMobileAuthClient.instance.signIn(key, email, password);

Future<String> verifySignIn(String key, String code) =>
    ClerkMobileAuthClient.instance.verifySignIn(key, code);

Future<void> resendSignInCode(String key) =>
    ClerkMobileAuthClient.instance.resendSignInCode(key);

Future<String> requestPasswordReset(String key, String email) =>
    ClerkMobileAuthClient.instance.requestPasswordReset(key, email);

Future<String> completePasswordReset(String key, String code, String newPassword) =>
    ClerkMobileAuthClient.instance.completePasswordReset(key, code, newPassword);

Future<void> signInSocial(String key, String provider, String callbackURL) =>
    ClerkMobileAuthClient.instance.signInSocial(key, provider, callbackURL);

Future<String> currentUser(String key) =>
    ClerkMobileAuthClient.instance.currentUser(key);

Future<String> updateUserProfile(String key, String name) =>
    ClerkMobileAuthClient.instance.updateUserProfile(key, name);

Future<void> openUserProfile(String key) =>
    ClerkMobileAuthClient.instance.openUserProfile(key);

Future<String> accessToken(String key) =>
    ClerkMobileAuthClient.instance.accessToken(key);

Future<void> signOut(String key) =>
    ClerkMobileAuthClient.instance.signOut(key);

Future<void> deleteAccount(String key) =>
    ClerkMobileAuthClient.instance.deleteAccount(key);
