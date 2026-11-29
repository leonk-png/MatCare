import 'dart:convert';

import '../models/birth_plan_model.dart';
import 'secure_local_preferences.dart';

/// Storage service for user's interactive birth plan preferences.
class BirthPlanStorage {
  BirthPlanStorage._();

  static const String _kKeyBirthPlan = 'matcare_birth_plan_data';

  /// Loads the saved birth plan or returns default preferences.
  static Future<BirthPlan> loadBirthPlan() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyBirthPlan);
    if (raw == null || raw.trim().isEmpty) {
      return BirthPlan.defaults();
    }
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return BirthPlan.fromJson(json);
    } catch (_) {
      return BirthPlan.defaults();
    }
  }

  /// Persists the updated birth plan.
  static Future<void> saveBirthPlan(BirthPlan plan) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_kKeyBirthPlan, jsonEncode(plan.toJson()));
  }

  /// Clears the birth plan.
  static Future<void> clearBirthPlan() async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.remove(_kKeyBirthPlan);
  }
}
