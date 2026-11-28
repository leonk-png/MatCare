import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Data class representing user consent states for tracking & storage.
class TrackingConsentState {
  final bool hasAnswered;
  final bool strictlyNecessary; // Always true
  final bool functional;
  final bool analytics;
  final DateTime? updatedAt;

  const TrackingConsentState({
    required this.hasAnswered,
    this.strictlyNecessary = true,
    required this.functional,
    required this.analytics,
    this.updatedAt,
  });

  static const TrackingConsentState initial = TrackingConsentState(
    hasAnswered: false,
    strictlyNecessary: true,
    functional: true,
    analytics: false,
  );
}

/// Service managing tracking, cookie, and telemetry consent preferences.
class TrackingConsentService {
  TrackingConsentService._();
  static final TrackingConsentService instance = TrackingConsentService._();

  static const String _prefHasAnswered = 'matcare_tracking_consent_answered';
  static const String _prefFunctional = 'matcare_tracking_consent_functional';
  static const String _prefAnalytics = 'matcare_tracking_consent_analytics';
  static const String _prefTimestamp = 'matcare_tracking_consent_timestamp';

  final ValueNotifier<TrackingConsentState> consentNotifier =
      ValueNotifier<TrackingConsentState>(TrackingConsentState.initial);

  bool _initialized = false;

  /// Loads saved consent preferences from SharedPreferences.
  Future<TrackingConsentState> load() async {
    if (_initialized) return consentNotifier.value;

    final prefs = await SharedPreferences.getInstance();
    final hasAnswered = prefs.getBool(_prefHasAnswered) ?? false;
    final functional = prefs.getBool(_prefFunctional) ?? true;
    final analytics = prefs.getBool(_prefAnalytics) ?? false;
    final timestampStr = prefs.getString(_prefTimestamp);
    final timestamp = timestampStr != null
        ? DateTime.tryParse(timestampStr)
        : null;

    final state = TrackingConsentState(
      hasAnswered: hasAnswered,
      strictlyNecessary: true,
      functional: functional,
      analytics: analytics,
      updatedAt: timestamp,
    );

    consentNotifier.value = state;
    _initialized = true;
    return state;
  }

  /// Sets user consent for functional and analytics tracking.
  Future<void> updateConsent({
    required bool functional,
    required bool analytics,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    await prefs.setBool(_prefHasAnswered, true);
    await prefs.setBool(_prefFunctional, functional);
    await prefs.setBool(_prefAnalytics, analytics);
    await prefs.setString(_prefTimestamp, now.toIso8601String());

    consentNotifier.value = TrackingConsentState(
      hasAnswered: true,
      strictlyNecessary: true,
      functional: functional,
      analytics: analytics,
      updatedAt: now,
    );
  }

  /// Grants full consent (Accept All).
  Future<void> acceptAll() async {
    await updateConsent(functional: true, analytics: true);
  }

  /// Rejects all optional tracking (Reject Non-Essential).
  Future<void> rejectNonEssential() async {
    await updateConsent(functional: false, analytics: false);
  }

  /// Resets consent state to unanswered (for testing or user wipe).
  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefHasAnswered);
    await prefs.remove(_prefFunctional);
    await prefs.remove(_prefAnalytics);
    await prefs.remove(_prefTimestamp);

    consentNotifier.value = TrackingConsentState.initial;
  }
}
