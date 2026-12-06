import 'dart:convert';

import '../models/maternal_profile.dart';
import 'secure_local_preferences.dart';

/// Persists onboarding completion state and the maternal profile draft.
///
/// Health information is sensitive. Do not log profile data or expose it in
/// analytics. This profile remains local and uses platform secure storage;
/// authenticated cloud sync is a separate, opt-in capability.
class OnboardingStorage {
  OnboardingStorage._();

  static const String _kOnboardingCompleteKey = 'matcare_onboarding_complete';
  static const String _kProfileDraftKey = 'matcare_profile_draft';
  static const String _kJourneyChecklistKey = 'matcare_journey_checklist';
  static const String _kLastUserIdKey = 'matcare_last_user_id';
  static const String _kLastEmailKey = 'matcare_last_email';

  // ── Completion flag ─────────────────────────────────────────────────────

  /// Returns true if the user has already completed onboarding.
  static Future<bool> isOnboardingComplete() async {
    final prefs = await SecureLocalPreferences.getInstance();
    return await prefs.getBool(_kOnboardingCompleteKey) ?? false;
  }

  /// Marks onboarding as complete. Called only when "Start My Journey" is tapped.
  static Future<void> markOnboardingComplete() async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setBool(_kOnboardingCompleteKey, true);
  }

  /// Clears the onboarding flag and draft (useful for development/testing).
  static Future<void> resetOnboarding() async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.remove(_kOnboardingCompleteKey);
    await prefs.remove(_kProfileDraftKey);
    await prefs.remove(_kJourneyChecklistKey);
    await prefs.remove('matcare_birth_checklist');
  }

  // ── Profile draft ────────────────────────────────────────────────────────

  /// Saves a draft of the profile as JSON. Overwrites any previous draft.
  static Future<void> saveProfileDraft(MaternalProfile profile) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final json = _profileToJson(profile);
    await prefs.setString(_kProfileDraftKey, jsonEncode(json));
  }

  /// Loads the last saved draft, or returns [MaternalProfile.initial()] if none.
  static Future<MaternalProfile> loadProfileDraft() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kProfileDraftKey);
    if (raw == null) return MaternalProfile.initial();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return _profileFromJson(json);
    } catch (_) {
      return MaternalProfile.initial();
    }
  }

  /// Stores only completion state for the non-clinical Journey checklist.
  /// This remains separate from the maternal profile so it can be replaced by
  /// an authenticated backend without changing profile serialization.
  static Future<Set<String>> loadJourneyChecklist() async {
    final prefs = await SecureLocalPreferences.getInstance();
    return (await prefs.getStringList(_kJourneyChecklistKey) ??
            const <String>[])
        .toSet();
  }

  static Future<void> saveJourneyChecklist(Set<String> completedIds) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setStringList(_kJourneyChecklistKey, completedIds.toList());
  }

  // ── Last signed-in account metadata ─────────────────────────────────────

  static Future<String?> getLastUserId() async {
    final prefs = await SecureLocalPreferences.getInstance();
    return prefs.getString(_kLastUserIdKey);
  }

  static Future<void> setLastUserId(String? userId) async {
    final prefs = await SecureLocalPreferences.getInstance();
    if (userId == null || userId.trim().isEmpty) {
      await prefs.remove(_kLastUserIdKey);
    } else {
      await prefs.setString(_kLastUserIdKey, userId.trim());
    }
  }

  static Future<String?> getLastEmail() async {
    final prefs = await SecureLocalPreferences.getInstance();
    return prefs.getString(_kLastEmailKey);
  }

  static Future<void> setLastEmail(String? email) async {
    final prefs = await SecureLocalPreferences.getInstance();
    if (email == null || email.trim().isEmpty) {
      await prefs.remove(_kLastEmailKey);
    } else {
      await prefs.setString(_kLastEmailKey, email.trim());
    }
  }

  // ── JSON serialization ───────────────────────────────────────────────────

  static Map<String, dynamic> _profileToJson(MaternalProfile p) => {
    'userName': p.userName,
    'pregnancyDateMethod': p.pregnancyDateMethod?.index,
    'dueDate': p.dueDate?.toIso8601String(),
    'lastMenstrualPeriod': p.lastMenstrualPeriod?.toIso8601String(),
    'pregnancyWeekNumber': p.pregnancyWeekNumber,
    'pregnancyTimelineProvenance': p.pregnancyTimelineProvenance.index,
    'conditions': p.conditions.map((c) => c.index).toList(),
    'otherConditionDetail': p.otherConditionDetail,
    'conditionsProvenance': p.conditionsProvenance.index,
    'allergiesText': p.allergiesText,
    'allergiesProvenance': p.allergiesProvenance.index,
    'heightCm': p.heightCm,
    'preferHeightInFeet': p.preferHeightInFeet,
    'heightProvenance': p.heightProvenance.index,
    'prePregnancyWeightKg': p.prePregnancyWeightKg,
    'preferWeightInLbs': p.preferWeightInLbs,
    'weightProvenance': p.weightProvenance.index,
    'bloodType': p.bloodType?.index,
    'bloodTypeProvenance': p.bloodTypeProvenance.index,
    'emergencyContactName': p.emergencyContactName,
    'emergencyContactPhone': p.emergencyContactPhone,
    'emergencyContactRelationship': p.emergencyContactRelationship,
    'emergencyContactProvenance': p.emergencyContactProvenance.index,
    'enabledNotifications': p.enabledNotifications.map((n) => n.index).toList(),
    'notificationProvenance': p.notificationProvenance.index,
    'onboardingComplete': p.onboardingComplete,
  };

  static MaternalProfile _profileFromJson(Map<String, dynamic> j) {
    T? enumAt<T>(List<T> values, dynamic index) {
      if (index is! num) return null;
      final i = index.toInt();
      return i >= 0 && i < values.length ? values[i] : null;
    }

    DataProvenance provenance(dynamic index) =>
        enumAt(DataProvenance.values, index) ?? DataProvenance.skipped;

    return MaternalProfile(
      userName: j['userName'] as String?,
      pregnancyDateMethod: enumAt(
        PregnancyDateMethod.values,
        j['pregnancyDateMethod'],
      ),
      dueDate: j['dueDate'] != null
          ? DateTime.tryParse(j['dueDate'] as String)
          : null,
      lastMenstrualPeriod: j['lastMenstrualPeriod'] != null
          ? DateTime.tryParse(j['lastMenstrualPeriod'] as String)
          : null,
      pregnancyWeekNumber: j['pregnancyWeekNumber'] as int?,
      pregnancyTimelineProvenance: provenance(j['pregnancyTimelineProvenance']),
      conditions: ((j['conditions'] as List?) ?? const [])
          .map((e) => enumAt(PreExistingCondition.values, e))
          .whereType<PreExistingCondition>()
          .toSet(),
      otherConditionDetail: j['otherConditionDetail'] as String?,
      conditionsProvenance: provenance(j['conditionsProvenance']),
      allergiesText: j['allergiesText'] as String?,
      allergiesProvenance: provenance(j['allergiesProvenance']),
      heightCm: (j['heightCm'] as num?)?.toDouble(),
      preferHeightInFeet: j['preferHeightInFeet'] as bool? ?? false,
      heightProvenance: provenance(j['heightProvenance']),
      prePregnancyWeightKg: (j['prePregnancyWeightKg'] as num?)?.toDouble(),
      preferWeightInLbs: j['preferWeightInLbs'] as bool? ?? false,
      weightProvenance: provenance(j['weightProvenance']),
      bloodType: enumAt(BloodType.values, j['bloodType']),
      bloodTypeProvenance: provenance(j['bloodTypeProvenance']),
      emergencyContactName: j['emergencyContactName'] as String?,
      emergencyContactPhone: j['emergencyContactPhone'] as String?,
      emergencyContactRelationship:
          j['emergencyContactRelationship'] as String?,
      emergencyContactProvenance: provenance(j['emergencyContactProvenance']),
      enabledNotifications:
          ((j['enabledNotifications'] as List?) ?? const [])
              .map((e) => enumAt(NotificationPreference.values, e))
              .whereType<NotificationPreference>()
              .toSet(),
      notificationProvenance: provenance(j['notificationProvenance']),
      onboardingComplete: j['onboardingComplete'] as bool? ?? false,
    );
  }
}
