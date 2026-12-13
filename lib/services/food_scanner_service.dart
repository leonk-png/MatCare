import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/food_safety_database.dart';
import '../models/food_item.dart';
import '../models/food_safety.dart';

/// Sends food images only to MatCare's Worker proxy, with a local estimate
/// when the Worker is unavailable.
class FoodScannerService {
  FoodScannerService({String? workerBaseUrl, http.Client? httpClient})
    : _workerBaseUrl = (workerBaseUrl ?? _envWorkerBaseUrl).trim(),
      _httpClient = httpClient ?? http.Client();

  final String _workerBaseUrl;
  final http.Client _httpClient;

  static const String _configuredWorkerBaseUrl = String.fromEnvironment(
    'MATCARE_API_BASE_URL',
  );
  static String get _envWorkerBaseUrl => _configuredWorkerBaseUrl.isNotEmpty
      ? _configuredWorkerBaseUrl
      : kReleaseMode
      ? 'https://matcare.dpdns.org'
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:8787'
      : 'http://127.0.0.1:8787';

  /// Analyze a food image and return a parsed [FoodItem].
  /// Falls back to an offline estimate if the Worker is unavailable.
  Future<FoodItem> scanFoodImage(File imageFile) async {
    if (!imageFile.existsSync()) {
      throw const FileSystemException('Food image file does not exist');
    }

    final imageBytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(imageBytes);

    // Images only leave the device through MatCare's rate-limited Worker proxy.
    if (_workerBaseUrl.isNotEmpty) {
      try {
        final item = await _scanWithWorker(base64Image, imageFile.path);
        if (item != null) return item;
      } catch (_) {
        // Fall through to the clearly labelled local estimate.
      }
    }

    // Graceful offline fallback estimation.
    return _offlineFallback(imageFile.path);
  }

  Future<FoodItem?> _scanWithWorker(
    String base64Image,
    String imagePath,
  ) async {
    final endpoint = Uri.parse('$_workerBaseUrl/api/ai/food-scan');
    final response = await _httpClient
        .post(
          endpoint,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'image': base64Image,
            'mimeType': _mimeTypeFor(imagePath),
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (response.statusCode != 200) return null;
    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic> || json['success'] != true) return null;
    final data = json['data'] as Map<String, dynamic>?;
    if (data == null) return null;

    final name = (data['name'] as String?)?.trim() ?? 'Pictured Meal';
    final calories = (data['calories'] as num?)?.toDouble() ?? 350.0;
    final protein = (data['protein'] as num?)?.toDouble() ?? 15.0;
    final carbs = (data['carbs'] as num?)?.toDouble() ?? 45.0;
    final fat = (data['fat'] as num?)?.toDouble() ?? 12.0;
    final quantity = (data['quantity'] as num?)?.toDouble() ?? 250.0;
    final unit = (data['unit'] as String?) ?? 'g';
    final pregnancyTip =
        (data['pregnancyTip'] as String?) ??
        'Provides balanced energy and essential nutrients.';

    final dbMatch = FoodSafetyDatabase.matchByName(name);
    final rawSafety = data['safetyStatus'] as String?;
    final safetyStatus = rawSafety != null
        ? FoodSafetyStatus.fromString(rawSafety)
        : (dbMatch?.status ?? FoodSafetyStatus.safe);
    final safetyReason =
        (data['safetyReason'] as String?) ??
        dbMatch?.summary ??
        'Safe when freshly prepared and cooked thoroughly.';
    final safetyRecommendation =
        (data['safetyRecommendation'] as String?) ??
        dbMatch?.safeAlternativeOrPreparation;

    return FoodItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      quantity: quantity,
      unit: unit,
      imageUrl: imagePath,
      pregnancyTip: pregnancyTip,
      safetyStatus: safetyStatus,
      safetyReason: safetyReason,
      safetyRecommendation: safetyRecommendation,
      timestamp: DateTime.now(),
    );
  }

  FoodItem _offlineFallback(String imagePath, [String? foodName]) {
    final name = foodName ?? 'Nutritious Meal';
    final dbMatch = FoodSafetyDatabase.matchByName(name);

    return FoodItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      calories: 320.0,
      protein: 16.0,
      carbs: 42.0,
      fat: 10.0,
      quantity: 180.0,
      unit: 'g',
      folateMcg: _estimateFolate(name),
      ironMg: _estimateIron(name),
      calciumMg: _estimateCalcium(name),
      cholineMg: _estimateCholine(name),
      dhaMg: _estimateDha(name),
      imageUrl: imagePath,
      pregnancyTip: 'Offline estimate: tap to adjust exact calories and macros. Ensure foods are freshly prepared and thoroughly cooked.',
      safetyStatus: dbMatch?.status ?? FoodSafetyStatus.safe,
      safetyReason: dbMatch?.summary ?? 'Safe when freshly prepared, thoroughly cooked, and kept at food-safe temperatures.',
      safetyRecommendation: dbMatch?.safeAlternativeOrPreparation ?? 'Ensure hot foods are steaming and produce is washed under clean running water.',
      timestamp: DateTime.now(),
    );
  }

  static double _estimateFolate(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('spinach') ||
        lower.contains('greens') ||
        lower.contains('lentil') ||
        lower.contains('bean')) {
      return 140.0;
    }
    if (lower.contains('orange') ||
        lower.contains('citrus') ||
        lower.contains('cereal') ||
        lower.contains('bread')) {
      return 90.0;
    }
    return 30.0;
  }

  static double _estimateIron(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('beef') ||
        lower.contains('meat') ||
        lower.contains('lentil') ||
        lower.contains('spinach')) {
      return 4.5;
    }
    if (lower.contains('chicken') ||
        lower.contains('fish') ||
        lower.contains('egg') ||
        lower.contains('bean')) {
      return 2.5;
    }
    return 1.2;
  }

  static double _estimateCalcium(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('milk') ||
        lower.contains('yogurt') ||
        lower.contains('cheese') ||
        lower.contains('dairy')) {
      return 300.0;
    }
    if (lower.contains('tofu') ||
        lower.contains('chia') ||
        lower.contains('kale') ||
        lower.contains('greens')) {
      return 150.0;
    }
    return 40.0;
  }

  static double _estimateCholine(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('egg')) {
      return 147.0; // 1 large egg has ~147 mg choline
    }
    if (lower.contains('salmon') ||
        lower.contains('beef') ||
        lower.contains('chicken') ||
        lower.contains('pork')) {
      return 75.0;
    }
    if (lower.contains('broccoli') ||
        lower.contains('bean') ||
        lower.contains('soy')) {
      return 45.0;
    }
    return 20.0;
  }

  static double _estimateDha(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('salmon') ||
        lower.contains('trout') ||
        lower.contains('sardine')) {
      return 250.0; // Rich in DHA
    }
    if (lower.contains('fish') ||
        lower.contains('tuna') ||
        lower.contains('seafood')) {
      return 120.0;
    }
    if (lower.contains('egg') ||
        lower.contains('walnut') ||
        lower.contains('chia') ||
        lower.contains('flax')) {
      return 40.0;
    }
    return 0.0;
  }

  static String _mimeTypeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
