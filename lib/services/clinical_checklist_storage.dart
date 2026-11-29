import 'dart:convert';

import 'secure_local_preferences.dart';

/// Local storage service for tracking prenatal test checklist completions and personal notes.
class ClinicalChecklistStorage {
  ClinicalChecklistStorage._();

  static const String _kKeyCompletedTests = 'matcare_clinical_tests_completed';
  static const String _kKeyTestNotes = 'matcare_clinical_tests_notes';
  static const String _kKeyTestDates = 'matcare_clinical_tests_dates';

  /// Returns set of IDs of completed clinical tests.
  static Future<Set<String>> getCompletedTestIds() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyCompletedTests);
    if (raw == null || raw.trim().isEmpty) return <String>{};
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// Toggle completion state for a test ID.
  static Future<void> setTestCompleted(String testId, bool isCompleted) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final set = await getCompletedTestIds();
    final dates = await getCompletionDates();

    if (isCompleted) {
      set.add(testId);
      dates[testId] = DateTime.now().toIso8601String();
    } else {
      set.remove(testId);
      dates.remove(testId);
    }

    await prefs.setString(_kKeyCompletedTests, jsonEncode(set.toList()));
    await prefs.setString(_kKeyTestDates, jsonEncode(dates));
  }

  /// Returns map of test ID to ISO completion date string.
  static Future<Map<String, String>> getCompletionDates() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyTestDates);
    if (raw == null || raw.trim().isEmpty) return <String, String>{};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return <String, String>{};
    }
  }

  /// Get personal notes for a specific test.
  static Future<String?> getTestNotes(String testId) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyTestNotes);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map[testId] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Save personal notes for a specific test.
  static Future<void> saveTestNotes(String testId, String notes) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyTestNotes);
    Map<String, dynamic> map = {};
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        map = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
    }
    if (notes.trim().isEmpty) {
      map.remove(testId);
    } else {
      map[testId] = notes.trim();
    }
    await prefs.setString(_kKeyTestNotes, jsonEncode(map));
  }
}
