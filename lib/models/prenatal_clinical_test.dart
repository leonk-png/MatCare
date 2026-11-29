import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Pregnancy trimesters for clinical grouping.
enum PrenatalTrimester {
  first,
  second,
  third;

  String get displayName => switch (this) {
    PrenatalTrimester.first => '1st Trimester (Weeks 1–13)',
    PrenatalTrimester.second => '2nd Trimester (Weeks 14–27)',
    PrenatalTrimester.third => '3rd Trimester (Weeks 28–40+)',
  };

  String get shortName => switch (this) {
    PrenatalTrimester.first => '1st Trimester',
    PrenatalTrimester.second => '2nd Trimester',
    PrenatalTrimester.third => '3rd Trimester',
  };

  static PrenatalTrimester fromWeek(int week) {
    if (week <= 13) return PrenatalTrimester.first;
    if (week <= 27) return PrenatalTrimester.second;
    return PrenatalTrimester.third;
  }
}

/// A standard clinical prenatal test, screening, or clinical milestone.
class PrenatalClinicalTest {
  final String id;
  final String title;
  final String shortDescription;
  final String clinicalRationale;
  final int weekStart;
  final int weekEnd;
  final PrenatalTrimester trimester;
  final bool isKeyMilestone;
  final String whatToExpect;
  final List<String> questionsForDoctor;

  const PrenatalClinicalTest({
    required this.id,
    required this.title,
    required this.shortDescription,
    required this.clinicalRationale,
    required this.weekStart,
    required this.weekEnd,
    required this.trimester,
    this.isKeyMilestone = false,
    required this.whatToExpect,
    this.questionsForDoctor = const [],
  });

  String get weekRangeLabel => 'Weeks $weekStart–$weekEnd';

  bool isDueInWeek(int week) => week >= weekStart && week <= weekEnd;

  bool isPastDue(int week) => week > weekEnd;

  bool isUpcoming(int week) => week < weekStart;

  Color statusColor(BuildContext context, {required bool isCompleted, required int currentWeek}) {
    if (isCompleted) return MatCareTheme.successText;
    if (isDueInWeek(currentWeek)) return MatCareTheme.primaryPink;
    if (isPastDue(currentWeek)) return MatCareTheme.warning;
    return MatCareTheme.mutedColor(context);
  }
}
