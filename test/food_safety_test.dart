import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/data/food_safety_database.dart';
import 'package:flutter_application_2/models/food_item.dart';
import 'package:flutter_application_2/models/food_safety.dart';

void main() {
  group('FoodSafetyStatus', () {
    test('parses status correctly from various strings', () {
      expect(FoodSafetyStatus.fromString('safe'), FoodSafetyStatus.safe);
      expect(FoodSafetyStatus.fromString('Safe to Eat'), FoodSafetyStatus.safe);
      expect(FoodSafetyStatus.fromString('moderate'), FoodSafetyStatus.moderate);
      expect(FoodSafetyStatus.fromString('Caution: limit intake'), FoodSafetyStatus.moderate);
      expect(FoodSafetyStatus.fromString('avoid'), FoodSafetyStatus.avoid);
      expect(FoodSafetyStatus.fromString('Danger / Unsafe'), FoodSafetyStatus.avoid);
      expect(FoodSafetyStatus.fromString(null), FoodSafetyStatus.safe);
    });

    test('labels and emojis match clinical traffic light', () {
      expect(FoodSafetyStatus.safe.emoji, '🟢');
      expect(FoodSafetyStatus.moderate.emoji, '🟡');
      expect(FoodSafetyStatus.avoid.emoji, '🔴');
      expect(FoodSafetyStatus.safe.shortLabel, 'Safe');
      expect(FoodSafetyStatus.moderate.shortLabel, 'Caution');
      expect(FoodSafetyStatus.avoid.shortLabel, 'Avoid');
    });
  });

  group('FoodSafetyDatabase', () {
    test('contains comprehensive items across all key maternal categories', () {
      expect(FoodSafetyDatabase.allItems.length, greaterThanOrEqualTo(25));
      expect(FoodSafetyDatabase.categories, contains('Dairy & Cheese'));
      expect(FoodSafetyDatabase.categories, contains('Fish & Seafood'));
      expect(FoodSafetyDatabase.categories, contains('Meat & Poultry'));
      expect(FoodSafetyDatabase.categories, contains('Drinks & Caffeine'));
      expect(FoodSafetyDatabase.categories, contains('Eggs'));
      expect(FoodSafetyDatabase.categories, contains('Fruits & Vegetables'));
    });

    test('search filters by text query accurately', () {
      final brieResults = FoodSafetyDatabase.search('brie');
      expect(brieResults, isNotEmpty);
      expect(brieResults.first.status, FoodSafetyStatus.avoid);

      final salmonResults = FoodSafetyDatabase.search('salmon');
      expect(salmonResults, isNotEmpty);

      final coffeeResults = FoodSafetyDatabase.search('coffee');
      expect(coffeeResults, isNotEmpty);
      expect(coffeeResults.first.status, FoodSafetyStatus.moderate);
    });

    test('search filters by category and status', () {
      final avoidSeafood = FoodSafetyDatabase.search(
        '',
        category: 'Fish & Seafood',
        statusFilter: FoodSafetyStatus.avoid,
      );
      expect(avoidSeafood, isNotEmpty);
      for (final item in avoidSeafood) {
        expect(item.category, 'Fish & Seafood');
        expect(item.status, FoodSafetyStatus.avoid);
      }
    });

    test('matchByName accurately identifies common food names and aliases', () {
      final matchBrie = FoodSafetyDatabase.matchByName('Baked Brie and crackers');
      expect(matchBrie, isNotNull);
      expect(matchBrie!.status, FoodSafetyStatus.avoid);

      final matchSalmon = FoodSafetyDatabase.matchByName('Grilled Wild Salmon');
      expect(matchSalmon, isNotNull);
      expect(matchSalmon!.status, FoodSafetyStatus.safe);

      final matchEspresso = FoodSafetyDatabase.matchByName('Double Espresso Latte');
      expect(matchEspresso, isNotNull);
      expect(matchEspresso!.status, FoodSafetyStatus.moderate);

      final matchSprouts = FoodSafetyDatabase.matchByName('Alfalfa raw sprouts bowl');
      expect(matchSprouts, isNotNull);
      expect(matchSprouts!.status, FoodSafetyStatus.avoid);
    });
  });

  group('FoodItem with FoodSafety metadata', () {
    test('serializes and deserializes safetyStatus, safetyReason, and safetyRecommendation', () {
      final item = FoodItem(
        id: 'test_1',
        name: 'Cooked Salmon & Rice',
        calories: 450,
        protein: 35,
        carbs: 40,
        fat: 14,
        safetyStatus: FoodSafetyStatus.safe,
        safetyReason: 'High in DHA omega-3 and thoroughly cooked.',
        safetyRecommendation: 'Cook until internal temperature reaches 63°C.',
        timestamp: DateTime.now(),
      );

      final json = item.toJson();
      expect(json['safetyStatus'], 'safe');
      expect(json['safetyReason'], 'High in DHA omega-3 and thoroughly cooked.');
      expect(json['safetyRecommendation'], 'Cook until internal temperature reaches 63°C.');

      final restored = FoodItem.fromJson(json);
      expect(restored.safetyStatus, FoodSafetyStatus.safe);
      expect(restored.safetyReason, item.safetyReason);
      expect(restored.safetyRecommendation, item.safetyRecommendation);
    });

    test('handles legacy json without safety fields gracefully', () {
      final legacyJson = {
        'id': 'legacy_1',
        'name': 'Scrambled Eggs',
        'calories': 200.0,
        'protein': 14.0,
        'carbs': 2.0,
        'fat': 12.0,
      };

      final item = FoodItem.fromJson(legacyJson);
      expect(item.safetyStatus, isNull);
      expect(item.safetyReason, isNull);
    });
  });
}
