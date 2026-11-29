/// Postpartum profile tracking delivery and Fourth Trimester status.
class PostpartumProfile {
  final bool isPostpartumActive;
  final String babyName;
  final DateTime? babyBirthDate;
  final String birthType; // 'vaginal', 'assisted_vaginal', 'c_section'
  final double? birthWeightKg;
  final int? gestationalWeeksAtBirth;
  final String? notes;

  const PostpartumProfile({
    this.isPostpartumActive = false,
    this.babyName = 'Baby',
    this.babyBirthDate,
    this.birthType = 'vaginal',
    this.birthWeightKg,
    this.gestationalWeeksAtBirth,
    this.notes,
  });

  int get daysPostpartum {
    if (babyBirthDate == null) return 0;
    final diff = DateTime.now().difference(babyBirthDate!).inDays;
    return diff < 0 ? 0 : diff;
  }

  int get weeksPostpartum => (daysPostpartum / 7).floor();

  Map<String, dynamic> toJson() => {
        'isPostpartumActive': isPostpartumActive,
        'babyName': babyName,
        'babyBirthDate': babyBirthDate?.toIso8601String(),
        'birthType': birthType,
        'birthWeightKg': birthWeightKg,
        'gestationalWeeksAtBirth': gestationalWeeksAtBirth,
        'notes': notes,
      };

  factory PostpartumProfile.fromJson(Map<String, dynamic> json) => PostpartumProfile(
        isPostpartumActive: json['isPostpartumActive'] as bool? ?? false,
        babyName: json['babyName'] as String? ?? 'Baby',
        babyBirthDate: json['babyBirthDate'] != null ? DateTime.tryParse(json['babyBirthDate'] as String) : null,
        birthType: json['birthType'] as String? ?? 'vaginal',
        birthWeightKg: (json['birthWeightKg'] as num?)?.toDouble(),
        gestationalWeeksAtBirth: json['gestationalWeeksAtBirth'] as int?,
        notes: json['notes'] as String?,
      );

  PostpartumProfile copyWith({
    bool? isPostpartumActive,
    String? babyName,
    DateTime? babyBirthDate,
    String? birthType,
    double? birthWeightKg,
    int? gestationalWeeksAtBirth,
    String? notes,
  }) {
    return PostpartumProfile(
      isPostpartumActive: isPostpartumActive ?? this.isPostpartumActive,
      babyName: babyName ?? this.babyName,
      babyBirthDate: babyBirthDate ?? this.babyBirthDate,
      birthType: birthType ?? this.birthType,
      birthWeightKg: birthWeightKg ?? this.birthWeightKg,
      gestationalWeeksAtBirth: gestationalWeeksAtBirth ?? this.gestationalWeeksAtBirth,
      notes: notes ?? this.notes,
    );
  }
}

/// Standardized Edinburgh Postnatal Depression Scale (EPDS) screening assessment.
class EpdsAssessment {
  final String id;
  final DateTime recordedAt;
  final List<int> scores; // 10 questions, each 0-3
  final int totalScore; // sum 0-30
  final bool hasSelfHarmFlag; // question 10 > 0
  final String clinicalRecommendation;

  const EpdsAssessment({
    required this.id,
    required this.recordedAt,
    required this.scores,
    required this.totalScore,
    required this.hasSelfHarmFlag,
    required this.clinicalRecommendation,
  });

  static String determineRecommendation(int score, bool selfHarm) {
    if (selfHarm) {
      return 'URGENT: Thoughts of self-harm reported. Immediate support is critical. Please reach out to your OB/GYN, midwife, or the 24/7 maternal crisis hotline immediately.';
    }
    if (score >= 13) {
      return 'High probability of postpartum depression. A comprehensive clinical evaluation with your healthcare provider or perinatal mental health specialist is strongly recommended.';
    }
    if (score >= 10) {
      return 'Moderate distress score. Discuss how you are feeling with your healthcare team, partner, or family. Consider repeating this assessment in 1 to 2 weeks.';
    }
    return 'Low likelihood of depressive illness. Continue nurturing your emotional and physical recovery, and rest whenever possible.';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'recordedAt': recordedAt.toIso8601String(),
        'scores': scores,
        'totalScore': totalScore,
        'hasSelfHarmFlag': hasSelfHarmFlag,
        'clinicalRecommendation': clinicalRecommendation,
      };

  factory EpdsAssessment.fromJson(Map<String, dynamic> json) => EpdsAssessment(
        id: json['id'] as String,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        scores: (json['scores'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
        totalScore: (json['totalScore'] as num).toInt(),
        hasSelfHarmFlag: json['hasSelfHarmFlag'] as bool? ?? false,
        clinicalRecommendation: json['clinicalRecommendation'] as String? ?? '',
      );
}

/// EPDS standardized questions and answer options based on clinical protocol.
class EpdsQuestionsData {
  EpdsQuestionsData._();

  static const List<Map<String, dynamic>> questions = [
    {
      'number': 1,
      'text': 'I have been able to laugh and see the funny side of things:',
      'options': [
        {'text': 'As much as I always could', 'score': 0},
        {'text': 'Not quite so much now', 'score': 1},
        {'text': 'Definitely not so much now', 'score': 2},
        {'text': 'Not at all', 'score': 3},
      ],
    },
    {
      'number': 2,
      'text': 'I have looked forward with enjoyment to things:',
      'options': [
        {'text': 'As much as I ever did', 'score': 0},
        {'text': 'Rather less than I used to', 'score': 1},
        {'text': 'Definitely less than I used to', 'score': 2},
        {'text': 'Hardly at all', 'score': 3},
      ],
    },
    {
      'number': 3,
      'text': 'I have blamed myself unnecessarily when things went wrong:',
      'options': [
        {'text': 'Yes, most of the time', 'score': 3},
        {'text': 'Yes, some of the time', 'score': 2},
        {'text': 'Not very often', 'score': 1},
        {'text': 'No, never', 'score': 0},
      ],
    },
    {
      'number': 4,
      'text': 'I have been anxious or worried for no good reason:',
      'options': [
        {'text': 'No, not at all', 'score': 0},
        {'text': 'Hardly ever', 'score': 1},
        {'text': 'Yes, sometimes', 'score': 2},
        {'text': 'Yes, very often', 'score': 3},
      ],
    },
    {
      'number': 5,
      'text': 'I have felt scared or panicky for no very good reason:',
      'options': [
        {'text': 'Yes, quite a lot', 'score': 3},
        {'text': 'Yes, sometimes', 'score': 2},
        {'text': 'No, not much', 'score': 1},
        {'text': 'No, not at all', 'score': 0},
      ],
    },
    {
      'number': 6,
      'text': 'Things have been getting on top of me:',
      'options': [
        {'text': 'Yes, most of the time I haven’t been able to cope at all', 'score': 3},
        {'text': 'Yes, sometimes I haven’t been coping as well as usual', 'score': 2},
        {'text': 'No, most of the time I have coped quite well', 'score': 1},
        {'text': 'No, I have been coping as well as ever', 'score': 0},
      ],
    },
    {
      'number': 7,
      'text': 'I have been so unhappy that I have had difficulty sleeping:',
      'options': [
        {'text': 'Yes, most of the time', 'score': 3},
        {'text': 'Yes, sometimes', 'score': 2},
        {'text': 'Not very often', 'score': 1},
        {'text': 'No, not at all', 'score': 0},
      ],
    },
    {
      'number': 8,
      'text': 'I have felt sad or miserable:',
      'options': [
        {'text': 'Yes, most of the time', 'score': 3},
        {'text': 'Yes, quite often', 'score': 2},
        {'text': 'Not very often', 'score': 1},
        {'text': 'No, not at all', 'score': 0},
      ],
    },
    {
      'number': 9,
      'text': 'I have been so unhappy that I have been crying:',
      'options': [
        {'text': 'Yes, most of the time', 'score': 3},
        {'text': 'Yes, quite often', 'score': 2},
        {'text': 'Only occasionally', 'score': 1},
        {'text': 'No, never', 'score': 0},
      ],
    },
    {
      'number': 10,
      'text': 'The thought of harming myself has occurred to me:',
      'options': [
        {'text': 'Yes, quite often', 'score': 3},
        {'text': 'Sometimes', 'score': 2},
        {'text': 'Hardly ever', 'score': 1},
        {'text': 'Never', 'score': 0},
      ],
    },
  ];
}

/// Lochia bleeding and physical postpartum recovery log.
class LochiaRecoveryLog {
  final String id;
  final DateTime recordedAt;
  final String stage; // 'rubra', 'serosa', 'alba'
  final String flow; // 'scant', 'light', 'moderate', 'heavy'
  final bool hasLargeClots; // Clots larger than a golf ball
  final int painRating; // 0 to 10
  final String incisionType; // 'c_section', 'perineal_tear', 'none'
  final String incisionHealing; // 'healing_well', 'mild_swelling', 'red_tender', 'oozing_warning'
  final bool hasFeverOrChills;
  final String? notes;

  const LochiaRecoveryLog({
    required this.id,
    required this.recordedAt,
    this.stage = 'rubra',
    this.flow = 'moderate',
    this.hasLargeClots = false,
    this.painRating = 2,
    this.incisionType = 'none',
    this.incisionHealing = 'healing_well',
    this.hasFeverOrChills = false,
    this.notes,
  });

  bool get hasRedFlags => hasLargeClots || hasFeverOrChills || flow == 'heavy' || incisionHealing == 'oozing_warning';

  Map<String, dynamic> toJson() => {
        'id': id,
        'recordedAt': recordedAt.toIso8601String(),
        'stage': stage,
        'flow': flow,
        'hasLargeClots': hasLargeClots,
        'painRating': painRating,
        'incisionType': incisionType,
        'incisionHealing': incisionHealing,
        'hasFeverOrChills': hasFeverOrChills,
        'notes': notes,
      };

  factory LochiaRecoveryLog.fromJson(Map<String, dynamic> json) => LochiaRecoveryLog(
        id: json['id'] as String,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        stage: json['stage'] as String? ?? 'rubra',
        flow: json['flow'] as String? ?? 'moderate',
        hasLargeClots: json['hasLargeClots'] as bool? ?? false,
        painRating: (json['painRating'] as num?)?.toInt() ?? 2,
        incisionType: json['incisionType'] as String? ?? 'none',
        incisionHealing: json['incisionHealing'] as String? ?? 'healing_well',
        hasFeverOrChills: json['hasFeverOrChills'] as bool? ?? false,
        notes: json['notes'] as String?,
      );
}

/// Newborn feeding log (breastfeeding, bottle, or pumping).
class NewbornFeedingLog {
  final String id;
  final DateTime recordedAt;
  final String method; // 'breast_left', 'breast_right', 'breast_both', 'bottle_breastmilk', 'bottle_formula', 'pump'
  final int? durationMinutes;
  final double? volumeMl;
  final String? notes;

  const NewbornFeedingLog({
    required this.id,
    required this.recordedAt,
    required this.method,
    this.durationMinutes,
    this.volumeMl,
    this.notes,
  });

  String get methodLabel => switch (method) {
        'breast_left' => 'Breast (Left)',
        'breast_right' => 'Breast (Right)',
        'breast_both' => 'Breast (Both sides)',
        'bottle_breastmilk' => 'Bottle (Pumped Milk)',
        'bottle_formula' => 'Bottle (Formula)',
        'pump' => 'Pumping Session',
        _ => method,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'recordedAt': recordedAt.toIso8601String(),
        'method': method,
        'durationMinutes': durationMinutes,
        'volumeMl': volumeMl,
        'notes': notes,
      };

  factory NewbornFeedingLog.fromJson(Map<String, dynamic> json) => NewbornFeedingLog(
        id: json['id'] as String,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        method: json['method'] as String? ?? 'breast_both',
        durationMinutes: (json['durationMinutes'] as num?)?.toInt(),
        volumeMl: (json['volumeMl'] as num?)?.toDouble(),
        notes: json['notes'] as String?,
      );
}

/// Newborn diaper log (wet, dirty, or both).
class NewbornDiaperLog {
  final String id;
  final DateTime recordedAt;
  final String type; // 'wet', 'dirty', 'both'
  final String color; // 'meconium_black', 'transitional_green', 'mustard_yellow', 'brown', 'red_warning'
  final String? consistency; // 'seedy', 'liquid', 'pasty', 'firm'
  final String? notes;

  const NewbornDiaperLog({
    required this.id,
    required this.recordedAt,
    required this.type,
    this.color = 'mustard_yellow',
    this.consistency,
    this.notes,
  });

  String get typeLabel => switch (type) {
        'wet' => 'Wet (Urine)',
        'dirty' => 'Dirty (Stool)',
        'both' => 'Both (Wet & Dirty)',
        _ => type,
      };

  String get colorLabel => switch (color) {
        'meconium_black' => 'Meconium (Dark Green/Black)',
        'transitional_green' => 'Transitional Green',
        'mustard_yellow' => 'Mustard Yellow (Normal breastfed)',
        'brown' => 'Brown/Tan (Formula fed)',
        'red_warning' => 'Red / Bloody (Seek guidance)',
        _ => color,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'recordedAt': recordedAt.toIso8601String(),
        'type': type,
        'color': color,
        'consistency': consistency,
        'notes': notes,
      };

  factory NewbornDiaperLog.fromJson(Map<String, dynamic> json) => NewbornDiaperLog(
        id: json['id'] as String,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        type: json['type'] as String? ?? 'wet',
        color: json['color'] as String? ?? 'mustard_yellow',
        consistency: json['consistency'] as String?,
        notes: json['notes'] as String?,
      );
}
