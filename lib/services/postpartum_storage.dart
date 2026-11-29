import 'dart:convert';

import '../models/postpartum_data.dart';
import 'secure_local_preferences.dart';

/// Local storage service for Postpartum (Fourth Trimester) recovery and newborn tracking.
class PostpartumStorage {
  PostpartumStorage._();

  static const String _kKeyProfile = 'matcare_postpartum_profile';
  static const String _kKeyEpds = 'matcare_postpartum_epds_history';
  static const String _kKeyLochia = 'matcare_postpartum_lochia_history';
  static const String _kKeyFeeding = 'matcare_postpartum_feeding_history';
  static const String _kKeyDiaper = 'matcare_postpartum_diaper_history';

  // ═══════════════════════════════════════════════════════════════════════════
  // Profile & Mode State
  // ═══════════════════════════════════════════════════════════════════════════
  static Future<PostpartumProfile> getProfile() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyProfile);
    if (raw == null || raw.trim().isEmpty) {
      return const PostpartumProfile();
    }
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return PostpartumProfile.fromJson(json);
    } catch (_) {
      return const PostpartumProfile();
    }
  }

  static Future<void> saveProfile(PostpartumProfile profile) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_kKeyProfile, jsonEncode(profile.toJson()));
  }

  static Future<void> setPostpartumActive(bool active, {DateTime? birthDate, String? babyName}) async {
    final current = await getProfile();
    final updated = current.copyWith(
      isPostpartumActive: active,
      babyBirthDate: birthDate ?? current.babyBirthDate ?? DateTime.now(),
      babyName: babyName ?? current.babyName,
    );
    await saveProfile(updated);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EPDS Assessments
  // ═══════════════════════════════════════════════════════════════════════════
  static Future<List<EpdsAssessment>> getEpdsHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyEpds);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => EpdsAssessment.fromJson(item))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveEpdsAssessment(EpdsAssessment assessment) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final history = await getEpdsHistory();
    final updated = [assessment, ...history];
    await prefs.setString(
      _kKeyEpds,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Lochia & Healing Logs
  // ═══════════════════════════════════════════════════════════════════════════
  static Future<List<LochiaRecoveryLog>> getLochiaHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyLochia);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => LochiaRecoveryLog.fromJson(item))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveLochiaLog(LochiaRecoveryLog log) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final history = await getLochiaHistory();
    final updated = [log, ...history];
    await prefs.setString(
      _kKeyLochia,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Feeding Logs
  // ═══════════════════════════════════════════════════════════════════════════
  static Future<List<NewbornFeedingLog>> getFeedingLogs() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyFeeding);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => NewbornFeedingLog.fromJson(item))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveFeedingLog(NewbornFeedingLog log) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final history = await getFeedingLogs();
    final updated = [log, ...history];
    await prefs.setString(
      _kKeyFeeding,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  static Future<int> getTodayFeedCount() async {
    final history = await getFeedingLogs();
    final now = DateTime.now();
    return history
        .where((f) =>
            f.recordedAt.year == now.year &&
            f.recordedAt.month == now.month &&
            f.recordedAt.day == now.day)
        .length;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Diaper Logs
  // ═══════════════════════════════════════════════════════════════════════════
  static Future<List<NewbornDiaperLog>> getDiaperLogs() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyDiaper);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => NewbornDiaperLog.fromJson(item))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveDiaperLog(NewbornDiaperLog log) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final history = await getDiaperLogs();
    final updated = [log, ...history];
    await prefs.setString(
      _kKeyDiaper,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  static Future<int> getTodayDiaperCount() async {
    final history = await getDiaperLogs();
    final now = DateTime.now();
    return history
        .where((d) =>
            d.recordedAt.year == now.year &&
            d.recordedAt.month == now.month &&
            d.recordedAt.day == now.day)
        .length;
  }
}
