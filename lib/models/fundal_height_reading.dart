import 'dart:convert';

import '../services/secure_local_preferences.dart';

/// Recorded fundal height measurement (in centimetres) from pubic bone to uterine fundus.
class FundalHeightReading {
  final double valueCm;
  final DateTime recordedAt;

  const FundalHeightReading({
    required this.valueCm,
    required this.recordedAt,
  });

  String get display => '${valueCm.toStringAsFixed(1)} cm';

  Map<String, dynamic> toJson() => {
    'valueCm': valueCm,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory FundalHeightReading.fromJson(Map<String, dynamic> json) =>
      FundalHeightReading(
        valueCm: (json['valueCm'] as num).toDouble(),
        recordedAt: DateTime.parse(json['recordedAt'] as String),
      );
}

/// Storage helper for fundal height readings and clinician visit questions.
class ClinicVisitDataStorage {
  ClinicVisitDataStorage._();

  static const String _kKeyFundalHistory = 'matcare_fundal_height_history';
  static const String _kKeyDoctorQuestions = 'matcare_doctor_visit_questions';

  static Future<List<FundalHeightReading>> getFundalHeightHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyFundalHistory);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => FundalHeightReading.fromJson(item))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<FundalHeightReading?> getLatestFundalHeight() async {
    final history = await getFundalHeightHistory();
    if (history.isEmpty) return null;
    return history.first;
  }

  static Future<void> saveFundalHeight(FundalHeightReading reading) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final history = await getFundalHeightHistory();
    final updated = [reading, ...history];
    await prefs.setString(
      _kKeyFundalHistory,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<String>> getDoctorQuestions() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_kKeyDoctorQuestions);
    if (raw == null || raw.trim().isEmpty) {
      return [
        'Are my blood pressure and weight gain on track for my gestational week?',
        'Which routine vaccines or screening tests are scheduled next?',
      ];
    }
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => e.toString()).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveDoctorQuestions(List<String> questions) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_kKeyDoctorQuestions, jsonEncode(questions));
  }
}
