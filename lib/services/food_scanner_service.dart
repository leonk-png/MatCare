import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../config/ai_build_config.dart';
import '../models/food_item.dart';

/// Service for analyzing food images using AI Vision models (Gemini / Groq),
/// with a graceful offline/local fallback.
/// Directly adapts the vision pipeline from cal_scanner with maternal health intelligence.
class FoodScannerService {
  FoodScannerService({
    String? geminiApiKey,
    String? groqApiKey,
    http.Client? httpClient,
  })  : _geminiApiKey = (geminiApiKey ?? _envGeminiApiKey).trim(),
        _groqApiKey = (groqApiKey ?? _envGroqApiKey).trim(),
        _httpClient = httpClient ?? http.Client();

  final String _geminiApiKey;
  final String _groqApiKey;
  final http.Client _httpClient;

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

    // 1. Try Gemini Vision if key is available
    if (hasGeminiKey) {
      try {
        final item = await _scanWithGemini(base64Image, imageFile.path);
        if (item != null) return item;
      } catch (_) {
        // Fall through to Groq or offline fallback
      }
    }

    // 2. Try Groq Vision if key is available
    if (hasGroqKey) {
      try {
        final item = await _scanWithGroq(base64Image, imageFile.path);
        if (item != null) return item;
      } catch (_) {
        // Fall through to offline fallback
      }
    }

    // 3. Graceful offline fallback estimation
    return _offlineFallback(imageFile.path);
  }

  Future<FoodItem?> _scanWithGemini(String base64Image, String imagePath) async {
    final endpoint = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent?key=$_geminiApiKey',
    );

    const promptText =
        'You are an expert clinical maternal nutritionist and food analyzer. '
        'Analyze this meal image. Identify the primary dish, estimate its calories (kcal), '
        'protein (g), carbs (g), and fat (g) for the pictured portion. '
        'Include a brief (1 sentence) maternal health insight (e.g., protein for fetal growth, iron, hydration, or food safety reminder). '
        'Respond ONLY with valid JSON with no markdown wrapping in this exact format: '
        '{"name": "Grilled Salmon & Quinoa", "calories": 420, "protein": 34, "carbs": 28, "fat": 18, "quantity": 250, "unit": "g", "pregnancyTip": "Excellent source of DHA omega-3 and iron for baby’s brain development."}';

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
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': 250,
      },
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
    final endpoint = Uri.parse('https://api.groq.com/openai/v1/chat/completions');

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
                    'Analyze this food image. Estimate calories, protein, carbs, and fat. '
                    'Return JSON only, no markdown, no explanation, in this exact format: '
                    '{"name": "Food name", "calories": 250, "protein": 15, "carbs": 30, "fat": 8, "quantity": 150, "pregnancyTip": "Nourishing meal rich in energy and macronutrients."}',
              },
            ],
          },
        ],
        'max_tokens': 250,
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
      return FoodItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: (json['name'] as String?)?.trim() ?? 'Scanned Meal',
        calories: ((json['calories'] as num?)?.toDouble() ?? 250.0).clamp(10.0, 3000.0),
        protein: ((json['protein'] as num?)?.toDouble() ?? 10.0).clamp(0.0, 200.0),
        carbs: ((json['carbs'] as num?)?.toDouble() ?? 30.0).clamp(0.0, 400.0),
        fat: ((json['fat'] as num?)?.toDouble() ?? 8.0).clamp(0.0, 150.0),
        quantity: (json['quantity'] as num?)?.toDouble() ?? 150.0,
        unit: (json['unit'] as String?) ?? 'g',
        imageUrl: imagePath,
        pregnancyTip: (json['pregnancyTip'] as String?) ??
            'Wholesome nutrient density supports maternal energy and fetal tissue growth.',
        timestamp: DateTime.now(),
      );
    } catch (_) {
      return _offlineFallback(imagePath);
    }
  }

  FoodItem _offlineFallback(String imagePath) {
    return FoodItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: 'Nutritious Meal',
      calories: 320.0,
      protein: 16.0,
      carbs: 42.0,
      fat: 10.0,
      quantity: 180.0,
      unit: 'g',
      imageUrl: imagePath,
      pregnancyTip:
          'Offline estimate: tap to adjust exact calories and macros. Ensure foods are freshly prepared and thoroughly cooked.',
      timestamp: DateTime.now(),
    );
  }

  static String _mimeTypeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
