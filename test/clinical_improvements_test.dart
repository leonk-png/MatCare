import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:flutter_application_2/models/food_item.dart';
import 'package:flutter_application_2/models/maternal_health_data.dart';
import 'package:flutter_application_2/services/nutrition_storage.dart';
import 'package:flutter_application_2/services/ai_assistant_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('A. Calorie Scanner & Maternal Nourishment', () {
    test('Dynamic trimester calorie goals calculate correctly above baseline', () {
      // 1st trimester (weeks 1-13): +0 kcal
      expect(NutritionStorage.calculateTrimesterCalorieTarget(5), 2000);
      expect(NutritionStorage.calculateTrimesterCalorieTarget(13), 2000);
      expect(NutritionStorage.getTrimesterNourishmentLabel(10), contains('1st Trimester'));

      // 2nd trimester (weeks 14-27): ~+340 kcal/day
      expect(NutritionStorage.calculateTrimesterCalorieTarget(14), 2340);
      expect(NutritionStorage.calculateTrimesterCalorieTarget(20), 2340);
      expect(NutritionStorage.calculateTrimesterCalorieTarget(27), 2340);
      expect(NutritionStorage.getTrimesterNourishmentLabel(20), contains('+340 kcal/day'));

      // 3rd trimester (weeks 28+): ~+450 kcal/day
      expect(NutritionStorage.calculateTrimesterCalorieTarget(28), 2450);
      expect(NutritionStorage.calculateTrimesterCalorieTarget(38), 2450);
      expect(NutritionStorage.getTrimesterNourishmentLabel(36), contains('+450 kcal/day'));
    });

    test('Critical maternal micronutrient targets match clinical RDA standards', () {
      expect(NutritionStorage.targetFolateMcg, 600.0);
      expect(NutritionStorage.targetIronMg, 27.0);
      expect(NutritionStorage.targetCalciumMg, 1000.0);
      expect(NutritionStorage.targetCholineMg, 450.0);
      expect(NutritionStorage.targetDhaMg, 250.0);
    });

    test('FoodItem preserves and scales critical micronutrients correctly', () {
      final item = FoodItem(
        id: 'spinach_salmon',
        name: 'Wild Salmon with Steamed Spinach',
        calories: 380,
        protein: 34,
        carbs: 8,
        fat: 16,
        quantity: 100,
        folateMcg: 140.0,
        ironMg: 3.5,
        calciumMg: 120.0,
        cholineMg: 85.0,
        dhaMg: 220.0,
        timestamp: DateTime(2026, 11, 30),
      );

      final json = item.toJson();
      final restored = FoodItem.fromJson(json);

      expect(restored.folateMcg, 140.0);
      expect(restored.ironMg, 3.5);
      expect(restored.calciumMg, 120.0);
      expect(restored.cholineMg, 85.0);
      expect(restored.dhaMg, 220.0);

      // Scale portion from 100g to 200g
      final scaled = item.scaledToQuantity(200);
      expect(scaled.quantity, 200.0);
      expect(scaled.calories, 760.0);
      expect(scaled.folateMcg, 280.0);
      expect(scaled.ironMg, 7.0);
      expect(scaled.calciumMg, 240.0);
      expect(scaled.cholineMg, 170.0);
      expect(scaled.dhaMg, 440.0);
    });
  });

  group('B. Contraction Timer & Kick Counter Standards', () {
    test('ContractionLog computes duration and intervals properly', () {
      final now = DateTime.now();
      final log = ContractionLog(
        durationSeconds: 60,
        intervalSeconds: 300,
        recordedAt: now,
      );

      expect(log.durationSeconds, 60);
      expect(log.intervalSeconds, 300);
      expect(log.durationDisplay, '60s');
      expect(log.intervalDisplay, '5.0m');
    });

    test('KickCounterLog stores count-to-10 data and duration', () {
      final now = DateTime.now();
      final kickSession = KickCounterLog(
        count: 10,
        durationSeconds: 2400, // 40 minutes
        recordedAt: now,
      );

      expect(kickSession.count, 10);
      expect(kickSession.durationSeconds, 2400);
    });
  });

  group('C. AI Care Assistant Emergency Triage & Context', () {
    test('Triage immediately detects vaginal bleeding as urgent', () {
      final urgent = DemoAiAssistantService.checkUrgent('I have some vaginal bleeding');
      expect(urgent, isNotNull);
      expect(urgent!.needsUrgentCare, isTrue);
      expect(urgent.text, contains('URGENT CARE NOTICE'));
    });

    test('Triage immediately detects severe epigastric pain as urgent', () {
      final urgent = DemoAiAssistantService.checkUrgent('I feel severe epigastric pain under my ribs');
      expect(urgent, isNotNull);
      expect(urgent!.needsUrgentCare, isTrue);
    });

    test('Triage immediately detects visual disturbances as urgent', () {
      final urgent = DemoAiAssistantService.checkUrgent('I am having visual disturbances and flashing lights');
      expect(urgent, isNotNull);
      expect(urgent!.needsUrgentCare, isTrue);
    });

    test('Triage immediately detects leaking amniotic fluid as urgent', () {
      final urgent = DemoAiAssistantService.checkUrgent('I think I have leaking amniotic fluid');
      expect(urgent, isNotNull);
      expect(urgent!.needsUrgentCare, isTrue);
    });

    test('Triage immediately detects reduced or absent fetal movements', () {
      final urgent = DemoAiAssistantService.checkUrgent('I have noticed reduced movement today');
      expect(urgent, isNotNull);
      expect(urgent!.needsUrgentCare, isTrue);
    });

    test('Routine educational query is not flagged as urgent', () {
      final nonUrgent = DemoAiAssistantService.checkUrgent('What foods are high in iron for breakfast?');
      expect(nonUrgent, isNull);
    });
  });
}
