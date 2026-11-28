import 'dart:convert';

import 'package:intl/intl.dart';

import '../models/food_item.dart';
import 'secure_local_preferences.dart';

/// Local storage service for the Nutrition and Calorie Tracker tool.
/// Keeps food entries, daily totals, and user goals private and offline.
class NutritionStorage {
  NutritionStorage._();

  static const String _kKeyDailyGoalCalories =
      'matcare_nutrition_goal_calories';
  static const String _kKeyDailyGoalProtein = 'matcare_nutrition_goal_protein';
  static const String _kKeyDailyGoalCarbs = 'matcare_nutrition_goal_carbs';
  static const String _kKeyDailyGoalFat = 'matcare_nutrition_goal_fat';
  static const String _kKeyPrefixDailyLog = 'matcare_food_log_';

  // Default maternal recommendations (can be customized)
  static const int defaultCaloriesGoal = 2200; // standard pregnancy target
  static const int defaultProteinGoal = 75; // grams
  static const int defaultCarbsGoal = 250; // grams
  static const int defaultFatGoal = 70; // grams

  static String _dateKey(DateTime date) {
    final format = DateFormat('yyyy-MM-dd');
    return '$_kKeyPrefixDailyLog${format.format(date)}';
  }

  /// Load all logged meals for a specific date.
  static Future<List<FoodItem>> getMealsForDate(DateTime date) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_dateKey(date));
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((item) => FoodItem.fromJson(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Add or update a meal item in the log for its recorded timestamp date.
  static Future<void> saveMeal(FoodItem item) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final key = _dateKey(item.timestamp);
    final meals = await getMealsForDate(item.timestamp);

    final existingIndex = meals.indexWhere((m) => m.id == item.id);
    if (existingIndex >= 0) {
      meals[existingIndex] = item;
    } else {
      meals.add(item);
    }

    final encoded = jsonEncode(meals.map((m) => m.toJson()).toList());
    await prefs.setString(key, encoded);
  }

  /// Delete a meal item by its ID.
  static Future<void> deleteMeal(String id, DateTime date) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final key = _dateKey(date);
    final meals = await getMealsForDate(date);
    meals.removeWhere((m) => m.id == id);
    final encoded = jsonEncode(meals.map((m) => m.toJson()).toList());
    await prefs.setString(key, encoded);
  }

  /// Get user's daily calorie goal.
  static Future<int> getCalorieGoal() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyDailyGoalCalories);
    if (raw == null) return defaultCaloriesGoal;
    return int.tryParse(raw) ?? defaultCaloriesGoal;
  }

  /// Set user's daily calorie goal.
  static Future<void> setCalorieGoal(int goal) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_kKeyDailyGoalCalories, goal.toString());
  }

  /// Get user's daily protein goal (grams).
  static Future<int> getProteinGoal() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyDailyGoalProtein);
    if (raw == null) return defaultProteinGoal;
    return int.tryParse(raw) ?? defaultProteinGoal;
  }

  /// Get user's daily carbs goal (grams).
  static Future<int> getCarbsGoal() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyDailyGoalCarbs);
    if (raw == null) return defaultCarbsGoal;
    return int.tryParse(raw) ?? defaultCarbsGoal;
  }

  /// Get user's daily fat goal (grams).
  static Future<int> getFatGoal() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyDailyGoalFat);
    if (raw == null) return defaultFatGoal;
    return int.tryParse(raw) ?? defaultFatGoal;
  }

  /// Save all macronutrient goals.
  static Future<void> setMacroGoals({
    required int calories,
    required int protein,
    required int carbs,
    required int fat,
  }) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_kKeyDailyGoalCalories, calories.toString());
    await prefs.setString(_kKeyDailyGoalProtein, protein.toString());
    await prefs.setString(_kKeyDailyGoalCarbs, carbs.toString());
    await prefs.setString(_kKeyDailyGoalFat, fat.toString());
  }
}
