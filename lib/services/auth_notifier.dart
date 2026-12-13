import 'package:flutter/foundation.dart';

import 'clerk_auth_service.dart';

/// Authentication state managed as a [ChangeNotifier].
///
/// Provides a single source of truth for whether the user is signed in,
/// who they are, and whether an async auth operation is in progress.
/// Widgets subscribe via [ListenableBuilder] or [AnimatedBuilder]; the
/// notifier fires [notifyListeners] on every state change.
///
/// Usage in a widget tree:
/// ```dart
/// final notifier = AuthNotifier()..initialize();
/// // then:
/// ListenableBuilder(
///   listenable: notifier,
///   builder: (context, _) => notifier.isSignedIn ? HomeScreen() : SignInScreen(),
/// )
/// ```
///
/// Or via a top-level [ValueNotifier]-like pattern registered in [main].
class AuthNotifier extends ChangeNotifier {
  static final AuthNotifier instance = AuthNotifier();

  AuthNotifier({ClerkAuthService? service})
    : _service = service ?? ClerkAuthService();

  final ClerkAuthService _service;

  // ── State ────────────────────────────────────────────────────────────

  ClerkAuthUser? _user;
  bool _initializing = true;
  bool _busy = false;
  String? _error;
  Future<void>? _initializeFuture;

  /// The currently signed-in user, or `null` if not authenticated.
  ClerkAuthUser? get user => _user;

  /// `true` while the first [initialize] call is pending.
  bool get initializing => _initializing;

  /// `true` while any auth operation (sign-in, sign-up, sign-out …) is running.
  bool get busy => _busy;

  /// The last error from an auth operation, cleared before each new call.
  String? get error => _error;

  /// Whether a valid session exists.
  bool get isSignedIn => _user != null;

  // ── Lifecycle ────────────────────────────────────────────────────────

  /// Load the persisted session on startup. Call once from [main] or the
  /// root widget's [initState]. Safe to call multiple times (idempotent after
  /// first completion).
  Future<void> initialize() async {
    if (_initializeFuture != null) return _initializeFuture!;
    _initializeFuture = _loadSession();
    return _initializeFuture!;
  }

  Future<void> refresh() => _loadSession();

  Future<void> _loadSession() async {
    _initializing = true;
    notifyListeners();
    try {
      _user = await _service.currentUser();
    } catch (_) {
      _user = null;
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  // ── Auth operations ──────────────────────────────────────────────────

  /// Sign up with email, password, and display name.
  ///
  /// Returns `true` on success (session active), or `false` if email
  /// verification is pending (the caller should show the OTP input).
  /// Throws [AuthNotifierException] on failure.
  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    _setBusy();
    try {
      await _service.signUp(email: email, password: password, name: name);
      _user = await _service.currentUser();
      _clearBusy();
      // If user is immediately active (no verification step), return true.
      return _user != null;
    } on ClerkEmailVerificationPending {
      _clearBusy();
      return false; // caller shows OTP screen
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Verify the email OTP code sent after [signUp].
  Future<void> verifySignUp(String code) async {
    _setBusy();
    try {
      await _service.verifySignUp(code);
      _user = await _service.currentUser();
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Sign in with email and password.
  ///
  /// Returns `true` when session is active, or `false` when a 2FA / device
  /// trust OTP code is required (the caller should show the verify screen).
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy();
    try {
      await _service.signIn(email: email, password: password);
      _user = await _service.currentUser();
      _clearBusy();
      return _user != null;
    } on ClerkSignInVerificationPending {
      _clearBusy();
      return false;
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Verify the 2FA / device-trust OTP code sent after [signIn].
  Future<void> verifySignIn(String code) async {
    _setBusy();
    try {
      await _service.verifySignIn(code);
      _user = await _service.currentUser();
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Sign in via social provider (`'google'` or `'apple'`).
  /// Opens an external browser; the result arrives via deep-link.
  Future<void> signInSocial(String provider) async {
    _setBusy();
    try {
      await _service.signInSocial(
        provider: provider,
        callbackURL: 'matcare://oauth-callback',
      );
      // The session is not complete until the deep-link returns.
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Complete the OAuth flow after the deep-link callback returns.
  /// Call this from your deep-link handler.
  Future<void> handleOAuthCallback() async {
    _setBusy();
    try {
      _user = await _service.currentUser();
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Resend the 2FA / sign-in verification code.
  Future<void> resendSignInCode() async {
    _setBusy();
    try {
      await _service.resendSignInCode();
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Step 1 of forgot-password: request a reset code via email.
  Future<void> requestPasswordReset(String email) async {
    _setBusy();
    try {
      await _service.requestPasswordReset(email);
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Step 2 of forgot-password: submit the code and new password.
  Future<void> completePasswordReset({
    required String code,
    required String newPassword,
  }) async {
    _setBusy();
    try {
      await _service.completePasswordReset(
        code: code,
        newPassword: newPassword,
      );
      _user = await _service.currentUser();
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Update the signed-in user's display name.
  Future<void> updateProfile({required String name}) async {
    _setBusy();
    try {
      final updated = await _service.updateUserProfile(name: name);
      _user = updated;
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Sign out and clear all cached state.
  Future<void> signOut() async {
    _setBusy();
    try {
      await _service.signOut();
      _user = null;
      _clearBusy();
    } catch (e) {
      // Always clear local state even if network sign-out fails.
      _user = null;
      _setError(_friendlyMessage(e));
    }
  }

  /// Permanently delete the account and cloud data.
  Future<void> deleteAccount() async {
    _setBusy();
    try {
      await _service.deleteAccount();
      _user = null;
      _clearBusy();
    } catch (e) {
      _setError(_friendlyMessage(e));
      rethrow;
    }
  }

  /// Clears the last error so the UI can dismiss the error widget.
  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  // ── Private helpers ──────────────────────────────────────────────────

  void _setBusy() {
    _busy = true;
    _error = null;
    notifyListeners();
  }

  void _clearBusy() {
    _busy = false;
    notifyListeners();
  }

  void _setError(String message) {
    _busy = false;
    _error = message;
    notifyListeners();
  }

  String _friendlyMessage(Object e) {
    final raw = e.toString();
    if (raw.contains('[object Object]') || raw.isEmpty) {
      return 'An unexpected error occurred. Please try again.';
    }
    return raw
        .replaceFirst('Exception: ', '')
        .replaceFirst('Error: ', '')
        .trim();
  }
}

/// Wraps an [AuthNotifier] error so callers can rethrow a typed exception.
class AuthNotifierException implements Exception {
  const AuthNotifierException(this.message);
  final String message;
  @override
  String toString() => message;
}
