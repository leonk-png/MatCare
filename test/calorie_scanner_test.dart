import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_2/models/food_item.dart';
import 'package:flutter_application_2/services/food_scanner_service.dart';
import 'package:flutter_application_2/services/nutrition_storage.dart';
import 'package:flutter_application_2/screens/calorie_scanner_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('FoodItem Model', () {
    test('serializes and deserializes correctly', () {
      final now = DateTime(2026, 11, 27, 12, 0);
      final item = FoodItem(
        id: 'food_1',
        name: 'Avocado Toast & Boiled Egg',
        calories: 340,
        protein: 14,
        carbs: 28,
        fat: 18,
        quantity: 150,
        unit: 'g',
        mealType: 'Breakfast',
        pregnancyTip: 'High in choline and folate for neural development.',
        timestamp: now,
      );

      final json = item.toJson();
      final restored = FoodItem.fromJson(json);

      expect(restored.id, 'food_1');
      expect(restored.name, 'Avocado Toast & Boiled Egg');
      expect(restored.calories, 340);
      expect(restored.protein, 14);
      expect(restored.carbs, 28);
      expect(restored.fat, 18);
      expect(restored.quantity, 150);
      expect(restored.unit, 'g');
      expect(restored.mealType, 'Breakfast');
      expect(restored.pregnancyTip, contains('folate'));
    });

    test('scales correctly when portion size changes', () {
      final item = FoodItem(
        id: 'food_2',
        name: 'Greek Yogurt Bowl',
        calories: 200,
        protein: 20,
        carbs: 10,
        fat: 5,
        quantity: 100,
        timestamp: DateTime.now(),
      );

      final scaled = item.scaledToQuantity(200); // 2x portion
      expect(scaled.quantity, 200);
      expect(scaled.calories, 400);
      expect(scaled.protein, 40);
      expect(scaled.carbs, 20);
      expect(scaled.fat, 10);
    });
  });

  group('NutritionStorage', () {
    test('saves, retrieves, and deletes meal items per date', () async {
      final date = DateTime(2026, 11, 27);
      final meal1 = FoodItem(
        id: 'm1',
        name: 'Grilled Salmon with Brown Rice',
        calories: 520,
        protein: 38,
        carbs: 45,
        fat: 16,
        timestamp: date,
      );
      final meal2 = FoodItem(
        id: 'm2',
        name: 'Spinach & Berry Smoothie',
        calories: 180,
        protein: 6,
        carbs: 32,
        fat: 2,
        timestamp: date,
      );

      // Save meals
      await NutritionStorage.saveMeal(meal1);
      await NutritionStorage.saveMeal(meal2);

      // Verify retrieval
      final retrieved = await NutritionStorage.getMealsForDate(date);
      expect(retrieved, hasLength(2));
      expect(
        retrieved.map((m) => m.name),
        containsAll([
          'Grilled Salmon with Brown Rice',
          'Spinach & Berry Smoothie',
        ]),
      );

      // Verify date isolation
      final otherDate = DateTime(2026, 11, 28);
      final emptyLog = await NutritionStorage.getMealsForDate(otherDate);
      expect(emptyLog, isEmpty);

      // Delete one meal
      await NutritionStorage.deleteMeal('m1', date);
      final afterDelete = await NutritionStorage.getMealsForDate(date);
      expect(afterDelete, hasLength(1));
      expect(afterDelete.first.name, 'Spinach & Berry Smoothie');
    });

    test('persists custom calorie and macro goals', () async {
      expect(
        await NutritionStorage.getCalorieGoal(),
        NutritionStorage.defaultCaloriesGoal,
      );

      await NutritionStorage.setMacroGoals(
        calories: 2400,
        protein: 90,
        carbs: 270,
        fat: 75,
      );

      expect(await NutritionStorage.getCalorieGoal(), 2400);
      expect(await NutritionStorage.getProteinGoal(), 90);
      expect(await NutritionStorage.getCarbsGoal(), 270);
      expect(await NutritionStorage.getFatGoal(), 75);
    });
  });

  group('FoodScannerService', () {
    test('falls back gracefully to offline estimation when the Worker is unavailable', () async {
      final tempDir = await Directory.systemTemp.createTemp('food_test');
      final testFile = File('${tempDir.path}/test_meal.jpg');
      await testFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]); // dummy JPEG bytes

      final service = FoodScannerService(workerBaseUrl: '');

      final result = await service.scanFoodImage(testFile);
      expect(result.name, isNotEmpty);
      expect(result.calories, greaterThan(0));
      expect(result.protein, greaterThan(0));
      expect(result.carbs, greaterThan(0));
      expect(result.fat, greaterThan(0));
      expect(result.pregnancyTip, isNotNull);

      await tempDir.delete(recursive: true);
    });

    test('does not call a provider directly when the Worker fails', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'food_worker_error',
      );
      final testFile = File('${tempDir.path}/meal.jpg');
      await testFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]);
      final client = _MockVisionClient(statusCode: 503, responseJson: '{}');
      final service = FoodScannerService(
        workerBaseUrl: 'https://proxy.example.com',
        httpClient: client,
      );

      final result = await service.scanFoodImage(testFile);
      expect(result.name, 'Nutritious Meal');
      expect(client.requests, 1);

      await tempDir.delete(recursive: true);
    });

    test('successfully parses meal data returned from Worker anonymous vision proxy', () async {
      final tempDir = await Directory.systemTemp.createTemp('food_worker_test');
      final testFile = File('${tempDir.path}/meal.jpg');
      await testFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]);

      final mockClient = _MockVisionClient(
        statusCode: 200,
        responseJson: jsonEncode({
          'success': true,
          'data': {
            'name': 'Sukuma Wiki & Ugali',
            'calories': 410,
            'protein': 12.0,
            'carbs': 75.0,
            'fat': 6.0,
            'quantity': 300.0,
            'unit': 'g',
            'pregnancyTip': 'High iron in sukuma wiki supports healthy blood volume during pregnancy.',
          },
        }),
      );

      final service = FoodScannerService(
        workerBaseUrl: 'https://proxy.example.com',
        httpClient: mockClient,
      );

      final result = await service.scanFoodImage(testFile);
      expect(result.name, 'Sukuma Wiki & Ugali');
      expect(result.calories, 410.0);
      expect(result.protein, 12.0);
      expect(result.pregnancyTip, contains('High iron'));

      await tempDir.delete(recursive: true);
    });
  });

  group('CalorieScannerScreen Widget', () {
    testWidgets('renders header, date strip, daily tracker, and empty state', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: CalorieScannerScreen()));

      await tester.pumpAndSettle();

      expect(find.text('Nutrition & Calorie Scanner'), findsOneWidget);
      expect(find.text('Is It Safe? Food Safety Guide'), findsOneWidget);
      expect(
        find.text('of 2340 kcal'),
        findsOneWidget,
      ); // dynamic trimester calorie goal (week 20)
      expect(find.text('Critical Maternal Micronutrients'), findsOneWidget);
      expect(find.text('Protein'), findsWidgets);
      expect(find.text('Carbs'), findsWidgets);
      expect(find.text('Fats'), findsWidgets);
      expect(find.text('Scan Food'), findsOneWidget);
      expect(find.text('Add Manually'), findsOneWidget);
      expect(find.text('No meals logged for this day'), findsOneWidget);
    });
  });
}

class _MockVisionClient extends http.BaseClient {
  _MockVisionClient({required this.statusCode, required this.responseJson});
  final int statusCode;
  final String responseJson;
  int requests = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests++;
    return http.StreamedResponse(
      Stream.value(utf8.encode(responseJson)),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }
}
