import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Clinical safety status for foods during pregnancy.
enum FoodSafetyStatus {
  safe,
  moderate,
  avoid;

  String get label => switch (this) {
    FoodSafetyStatus.safe => 'Safe to Eat',
    FoodSafetyStatus.moderate => 'In Moderation / Prepare with Care',
    FoodSafetyStatus.avoid => 'Avoid During Pregnancy',
  };

  String get shortLabel => switch (this) {
    FoodSafetyStatus.safe => 'Safe',
    FoodSafetyStatus.moderate => 'Caution',
    FoodSafetyStatus.avoid => 'Avoid',
  };

  String get emoji => switch (this) {
    FoodSafetyStatus.safe => '🟢',
    FoodSafetyStatus.moderate => '🟡',
    FoodSafetyStatus.avoid => '🔴',
  };

  Color color(BuildContext context) {
    switch (this) {
      case FoodSafetyStatus.safe:
        return MatCareTheme.successText;
      case FoodSafetyStatus.moderate:
        return MatCareTheme.warning;
      case FoodSafetyStatus.avoid:
        return MatCareTheme.emergency;
    }
  }

  Color badgeBackgroundColor(BuildContext context) {
    switch (this) {
      case FoodSafetyStatus.safe:
        return const Color(0xFF2E7D32).withValues(alpha: 0.15);
      case FoodSafetyStatus.moderate:
        return const Color(0xFFED6C02).withValues(alpha: 0.15);
      case FoodSafetyStatus.avoid:
        return const Color(0xFFD32F2F).withValues(alpha: 0.15);
    }
  }

  IconData get icon => switch (this) {
    FoodSafetyStatus.safe => Icons.check_circle_rounded,
    FoodSafetyStatus.moderate => Icons.warning_amber_rounded,
    FoodSafetyStatus.avoid => Icons.dangerous_rounded,
  };

  static FoodSafetyStatus fromString(String? val) {
    if (val == null) return FoodSafetyStatus.safe;
    final lower = val.trim().toLowerCase();
    if (lower.contains('avoid') || lower.contains('unsafe') || lower.contains('danger') || lower.contains('do not eat')) {
      return FoodSafetyStatus.avoid;
    }
    if (lower.contains('moderate') || lower.contains('caution') || lower.contains('limit') || lower.contains('cook thoroughly')) {
      return FoodSafetyStatus.moderate;
    }
    return FoodSafetyStatus.safe;
  }
}

/// A food or ingredient entry in the pregnancy food safety reference guide.
class FoodSafetyItem {
  final String id;
  final String name;
  final String category;
  final FoodSafetyStatus status;
  final String summary;
  final String? riskDescription;
  final String? safeAlternativeOrPreparation;
  final List<String> keyNutrients;
  final List<String> aliases;

  const FoodSafetyItem({
    required this.id,
    required this.name,
    required this.category,
    required this.status,
    required this.summary,
    this.riskDescription,
    this.safeAlternativeOrPreparation,
    this.keyNutrients = const [],
    this.aliases = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'status': status.name,
    'summary': summary,
    'riskDescription': riskDescription,
    'safeAlternativeOrPreparation': safeAlternativeOrPreparation,
    'keyNutrients': keyNutrients,
    'aliases': aliases,
  };

  factory FoodSafetyItem.fromJson(Map<String, dynamic> json) => FoodSafetyItem(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    category: json['category'] as String? ?? 'General',
    status: FoodSafetyStatus.fromString(json['status'] as String?),
    summary: json['summary'] as String? ?? '',
    riskDescription: json['riskDescription'] as String?,
    safeAlternativeOrPreparation: json['safeAlternativeOrPreparation'] as String?,
    keyNutrients: (json['keyNutrients'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    aliases: (json['aliases'] as List?)?.map((e) => e.toString()).toList() ?? const [],
  );
}
