import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/ai_build_config.dart';
import '../data/food_safety_database.dart';
import '../models/food_item.dart';
import '../models/food_safety.dart';

/// Service for analyzing food images using AI Vision models (Gemini / Groq),
/// with a graceful offline/local fallback.
/// Directly adapts the vision pipeline from cal_scanner with maternal health intelligence.
class FoodScannerService {
  FoodScannerService({
    String? geminiApiKey,
    String? groqApiKey,
    String? workerBaseUrl,
    http.Client? httpClient,
  }) : _geminiApiKey = (geminiApiKey ?? _envGeminiApiKey).trim(),
       _groqApiKey = (groqApiKey ?? _envGroqApiKey).trim(),
       _workerBaseUrl = (workerBaseUrl ?? _envWorkerBaseUrl).trim(),
       _httpClient = httpClient ?? http.Client();

  final String _geminiApiKey;
  final String _groqApiKey;
  final String _workerBaseUrl;
  final http.Client _httpClient;

  static const String _envWorkerBaseUrl = String.fromEnvironment(
    'MATCARE_API_BASE_URL',
    defaultValue: kReleaseMode
        ? 'https://matcare.dpdns.org'
        : 'http://127.0.0.1:8787',
  );

  static const String _envGeminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: AiBuildConfig.defaultGeminiApiKey,
  );

  static const String _envGroqApiKey = String.fromEnvironment(
    'GROQ_API_KEY',
    defaultValue: '',
  );

  static const String _geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: AiBuildConfig.defaultGeminiModel,
  );

  bool get hasGeminiKey => _geminiApiKey.isNotEmpty;
  bool get hasGroqKey => _groqApiKey.isNotEmpty;

  /// Analyze a food image and return a parsed [FoodItem].
  /// Falls back to offline estimation if network is unavailable or keys are missing.
  Future<FoodItem> scanFoodImage(File imageFile) async {
    if (!imageFile.existsSync()) {
      throw const FileSystemException('Food image file does not exist');
    }

    final imageBytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(imageBytes);

    // 1. Try Cloudflare Worker anonymous vision proxy first (no client API keys required)
    if (_workerBaseUrl.isNotEmpty) {
      try {
        final item = await _scanWithWorker(base64Image, imageFile.path);
        if (item != null) return item;
      } catch (_) {
        // Fall through to direct keys or offline fallback
      }
    }

    // 2. Try Gemini Vision if key is available
    if (hasGeminiKey) {
      try {
        final item = await _scanWithGemini(base64Image, imageFile.path);
        if (item != null) return item;
      } catch (_) {
        // Fall through to Groq or offline fallback
      }
    }

    // 3. Try Groq Vision if key is available
    if (hasGroqKey) {
      try {
        final item = await _scanWithGroq(base64Image, imageFile.path);
        if (item != null) return item;
      } catch (_) {
        // Fall through to offline fallback
      }
    }

    // 4. Graceful offline fallback estimation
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

  Future<FoodItem?> _scanWithGemini(
    String base64Image,
    String imagePath,
  ) async {
    final endpoint = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent?key=$_geminiApiKey',
    );

    const promptText =
        'You are an expert clinical maternal obstetric nutritionist and food safety specialist. '
        'Analyze this meal image. Identify the primary dish, estimate its calories (kcal), '
        'protein (g), carbs (g), and fat (g) for the pictured portion. '
        'Assess maternal pregnancy food safety risk (Listeria, Toxoplasmosis, Salmonella, Mercury, raw/unpasteurized ingredients). '
        'Assign safetyStatus: "safe", "moderate", or "avoid". '
        'Provide safetyReason (1 sentence on risks or safety factors) and safetyRecommendation (preparation/serving guidance). '
        'Include a brief (1 sentence) maternal health benefit insight (pregnancyTip). '
        'Respond ONLY with valid JSON with no markdown wrapping in this exact format: '
        '{"name": "Grilled Salmon & Quinoa", "calories": 420, "protein": 34, "carbs": 28, "fat": 18, "quantity": 250, "unit": "g", "pregnancyTip": "Excellent source of DHA omega-3 and iron for baby’s brain development.", "safetyStatus": "safe", "safetyReason": "Cooked salmon is low in mercury and free of parasites when cooked through.", "safetyRecommendation": "Ensure internal temperature reaches 63°C (145°F)."}';

    final body = {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'inline_data': {
                'mime_type': _mimeTypeFor(imagePath),
                'data': base64Image,
              },
            },
            {'text': promptText},
          ],
        },
      ],
      'generationConfig': {'temperature': 0.2, 'maxOutputTokens': 400},
    };

    final response = await _httpClient.post(
      endpoint,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) return null;

    final decoded = jsonDecode(response.body);
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;

    final parts = candidates[0]['content']?['parts'] as List?;
    if (parts == null || parts.isEmpty) return null;

    final text = parts[0]['text'] as String?;
    if (text == null) return null;

    return _parseNutritionJson(text, imagePath);
  }

  Future<FoodItem?> _scanWithGroq(String base64Image, String imagePath) async {
    final endpoint = Uri.parse(
      'https://api.groq.com/openai/v1/chat/completions',
    );

    final response = await _httpClient.post(
      endpoint,
      headers: {
        'Authorization': 'Bearer $_groqApiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'meta-llama/llama-4-scout-17b-16e-instruct',
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:${_mimeTypeFor(imagePath)};base64,$base64Image',
                },
              },
              {
                'type': 'text',
                'text':
                    'Analyze this food image for a pregnant mother. Estimate calories, protein, carbs, and fat. '
                    'Assess pregnancy safety (safe, moderate, or avoid) and note any bacterial/mercury/parasite risk. '
                    'Return JSON only, no markdown, no explanation, in this exact format: '
                    '{"name": "Food name", "calories": 250, "protein": 15, "carbs": 30, "fat": 8, "quantity": 150, "pregnancyTip": "Nourishing meal.", "safetyStatus": "safe", "safetyReason": "Safe when thoroughly cooked.", "safetyRecommendation": "Cook until steaming hot."}',
              },
            ],
          },
        ],
        'max_tokens': 350,
      }),
    );

    if (response.statusCode != 200) return null;

    final decoded = jsonDecode(response.body);
    final output = decoded['choices']?[0]?['message']?['content'] as String?;
    if (output == null) return null;

    return _parseNutritionJson(output, imagePath);
  }

  FoodItem _parseNutritionJson(String rawText, String imagePath) {
    final match = RegExp(r'\{[\s\S]*\}').firstMatch(rawText);
    if (match == null) {
      return _offlineFallback(imagePath);
    }

    try {
      final json = jsonDecode(match.group(0)!) as Map<String, dynamic>;
      final name = (json['name'] as String?)?.trim() ?? 'Scanned Meal';
      final dbMatch = FoodSafetyDatabase.matchByName(name);

      final rawSafety = json['safetyStatus'] as String?;
      final safetyStatus = rawSafety != null
          ? FoodSafetyStatus.fromString(rawSafety)
          : (dbMatch?.status ?? FoodSafetyStatus.safe);
      final safetyReason =
          (json['safetyReason'] as String?) ??
          dbMatch?.summary ??
          'Ensure food is cooked thoroughly and served piping hot.';
      final safetyRecommendation =
          (json['safetyRecommendation'] as String?) ??
          dbMatch?.safeAlternativeOrPreparation;

      return FoodItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        calories: ((json['calories'] as num?)?.toDouble() ?? 250.0).clamp(
          10.0,
          3000.0,
        ),
        protein: ((json['protein'] as num?)?.toDouble() ?? 10.0).clamp(
          0.0,
          200.0,
        ),
        carbs: ((json['carbs'] as num?)?.toDouble() ?? 30.0).clamp(0.0, 400.0),
        fat: ((json['fat'] as num?)?.toDouble() ?? 8.0).clamp(0.0, 150.0),
        quantity: (json['quantity'] as num?)?.toDouble() ?? 150.0,
        unit: (json['unit'] as String?) ?? 'g',
        folateMcg: ((json['folateMcg'] as num?)?.toDouble() ?? _estimateFolate(name)).clamp(0.0, 1000.0),
        ironMg: ((json['ironMg'] as num?)?.toDouble() ?? _estimateIron(name)).clamp(0.0, 100.0),
        calciumMg: ((json['calciumMg'] as num?)?.toDouble() ?? _estimateCalcium(name)).clamp(0.0, 2500.0),
        cholineMg: ((json['cholineMg'] as num?)?.toDouble() ?? _estimateCholine(name)).clamp(0.0, 1000.0),
        dhaMg: ((json['dhaMg'] as num?)?.toDouble() ?? _estimateDha(name)).clamp(0.0, 2000.0),
        imageUrl: imagePath,
        pregnancyTip: (json['pregnancyTip'] as String?) ?? 'Wholesome nutrient density supports maternal energy and fetal tissue growth.',
        safetyStatus: safetyStatus,
        safetyReason: safetyReason,
        safetyRecommendation: safetyRecommendation,
        timestamp: DateTime.now(),
      );
    } catch (_) {
      return _offlineFallback(imagePath);
    }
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
    if (lower.contains('spinach') || lower.contains('greens') || lower.contains('lentil') || lower.contains('bean')) {
      return 140.0;
    }
    if (lower.contains('orange') || lower.contains('citrus') || lower.contains('cereal') || lower.contains('bread')) {
      return 90.0;
    }
    return 30.0;
  }

  static double _estimateIron(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('beef') || lower.contains('meat') || lower.contains('lentil') || lower.contains('spinach')) {
      return 4.5;
    }
    if (lower.contains('chicken') || lower.contains('fish') || lower.contains('egg') || lower.contains('bean')) {
      return 2.5;
    }
    return 1.2;
  }

  static double _estimateCalcium(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('milk') || lower.contains('yogurt') || lower.contains('cheese') || lower.contains('dairy')) {
      return 300.0;
    }
    if (lower.contains('tofu') || lower.contains('chia') || lower.contains('kale') || lower.contains('greens')) {
      return 150.0;
    }
    return 40.0;
  }

  static double _estimateCholine(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('egg')) {
      return 147.0; // 1 large egg has ~147 mg choline
    }
    if (lower.contains('salmon') || lower.contains('beef') || lower.contains('chicken') || lower.contains('pork')) {
      return 75.0;
    }
    if (lower.contains('broccoli') || lower.contains('bean') || lower.contains('soy')) {
      return 45.0;
    }
    return 20.0;
  }

  static double _estimateDha(String foodName) {
    final lower = foodName.toLowerCase();
    if (lower.contains('salmon') || lower.contains('trout') || lower.contains('sardine')) {
      return 250.0; // Rich in DHA
    }
    if (lower.contains('fish') || lower.contains('tuna') || lower.contains('seafood')) {
      return 120.0;
    }
    if (lower.contains('egg') || lower.contains('walnut') || lower.contains('chia') || lower.contains('flax')) {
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
