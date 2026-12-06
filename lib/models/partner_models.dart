/// Granular data-sharing permissions controlled exclusively by the pregnant woman.
class PartnerPermissions {
  const PartnerPermissions({
    this.sharePregnancyOverview = true,
    this.shareBloodPressure = false,
    this.shareWeight = false,
    this.shareBloodSugar = false,
    this.shareSymptoms = false,
    this.shareMood = false,
    this.shareHealthUpdates = false,
    this.shareVisitSummaries = false,
    this.shareAppointments = true,
    this.shareBabyDevelopment = true,
  });

  final bool sharePregnancyOverview;
  final bool shareBloodPressure;
  final bool shareWeight;
  final bool shareBloodSugar;
  final bool shareSymptoms;
  final bool shareMood;
  final bool shareHealthUpdates;
  final bool shareVisitSummaries;
  final bool shareAppointments;
  final bool shareBabyDevelopment;

  factory PartnerPermissions.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PartnerPermissions();
    return PartnerPermissions(
      sharePregnancyOverview: json['sharePregnancyOverview'] as bool? ?? true,
      shareBloodPressure: json['shareBloodPressure'] as bool? ?? false,
      shareWeight: json['shareWeight'] as bool? ?? false,
      shareBloodSugar: json['shareBloodSugar'] as bool? ?? false,
      shareSymptoms: json['shareSymptoms'] as bool? ?? false,
      shareMood: json['shareMood'] as bool? ?? false,
      shareHealthUpdates: json['shareHealthUpdates'] as bool? ?? false,
      shareVisitSummaries: json['shareVisitSummaries'] as bool? ?? false,
      shareAppointments: json['shareAppointments'] as bool? ?? true,
      shareBabyDevelopment: json['shareBabyDevelopment'] as bool? ?? true,
    );
  }

  Map<String, Object?> toJson() => {
        'sharePregnancyOverview': sharePregnancyOverview,
        'shareBloodPressure': shareBloodPressure,
        'shareWeight': shareWeight,
        'shareBloodSugar': shareBloodSugar,
        'shareSymptoms': shareSymptoms,
        'shareMood': shareMood,
        'shareHealthUpdates': shareHealthUpdates,
        'shareVisitSummaries': shareVisitSummaries,
        'shareAppointments': shareAppointments,
        'shareBabyDevelopment': shareBabyDevelopment,
      };

  PartnerPermissions copyWith({
    bool? sharePregnancyOverview,
    bool? shareBloodPressure,
    bool? shareWeight,
    bool? shareBloodSugar,
    bool? shareSymptoms,
    bool? shareMood,
    bool? shareHealthUpdates,
    bool? shareVisitSummaries,
    bool? shareAppointments,
    bool? shareBabyDevelopment,
  }) {
    return PartnerPermissions(
      sharePregnancyOverview:
          sharePregnancyOverview ?? this.sharePregnancyOverview,
      shareBloodPressure: shareBloodPressure ?? this.shareBloodPressure,
      shareWeight: shareWeight ?? this.shareWeight,
      shareBloodSugar: shareBloodSugar ?? this.shareBloodSugar,
      shareSymptoms: shareSymptoms ?? this.shareSymptoms,
      shareMood: shareMood ?? this.shareMood,
      shareHealthUpdates: shareHealthUpdates ?? this.shareHealthUpdates,
      shareVisitSummaries: shareVisitSummaries ?? this.shareVisitSummaries,
      shareAppointments: shareAppointments ?? this.shareAppointments,
      shareBabyDevelopment: shareBabyDevelopment ?? this.shareBabyDevelopment,
    );
  }
}

class PartnerLink {
  const PartnerLink({
    required this.id,
    required this.inviteCode,
    required this.relationshipLabel,
    required this.status,
    required this.permissions,
    this.invitedEmail,
    this.motherName,
    this.motherEmail,
    this.partnerName,
    this.partnerEmail,
    this.expiresAt,
    this.approvedAt,
    this.revokedAt,
    this.createdAt,
  });

  final String id;
  final String inviteCode;
  final String? invitedEmail;
  final String relationshipLabel;
  final String status;
  final String? motherName;
  final String? motherEmail;
  final String? partnerName;
  final String? partnerEmail;
  final PartnerPermissions permissions;
  final DateTime? expiresAt;
  final DateTime? approvedAt;
  final DateTime? revokedAt;
  final DateTime? createdAt;

  bool get isApproved => status == 'approved';
  bool get isPendingApproval => status == 'pending_approval';
  bool get isPendingPartner => status == 'pending_partner';
  bool get isRevoked => status == 'revoked' || status == 'declined';

  factory PartnerLink.fromJson(Map<String, dynamic> json) {
    return PartnerLink(
      id: json['id'] as String? ?? '',
      inviteCode: json['inviteCode'] as String? ?? '',
      invitedEmail: json['invitedEmail'] as String?,
      relationshipLabel: json['relationshipLabel'] as String? ?? 'Partner',
      status: json['status'] as String? ?? 'pending_partner',
      motherName: json['motherName'] as String?,
      motherEmail: json['motherEmail'] as String?,
      partnerName: json['partnerName'] as String?,
      partnerEmail: json['partnerEmail'] as String?,
      permissions: PartnerPermissions.fromJson(
        json['permissions'] as Map<String, dynamic>?,
      ),
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
      approvedAt: DateTime.tryParse(json['approvedAt'] as String? ?? ''),
      revokedAt: DateTime.tryParse(json['revokedAt'] as String? ?? ''),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    );
  }
}

class PartnerPregnancyOverview {
  const PartnerPregnancyOverview({
    required this.id,
    this.pregnancyStartDate,
    this.estimatedDueDate,
    this.pregnancyStatus = 'active',
    this.pregnancyWeek,
  });

  final String id;
  final DateTime? pregnancyStartDate;
  final DateTime? estimatedDueDate;
  final String pregnancyStatus;
  final int? pregnancyWeek;

  int get resolvedWeek {
    if (pregnancyWeek != null && pregnancyWeek! >= 1 && pregnancyWeek! <= 42) {
      return pregnancyWeek!.clamp(1, 40);
    }
    if (estimatedDueDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final due = DateTime(
        estimatedDueDate!.year,
        estimatedDueDate!.month,
        estimatedDueDate!.day,
      );
      final elapsed = 280 - due.difference(today).inDays;
      return (elapsed ~/ 7 + 1).clamp(1, 40);
    }
    return 1;
  }

  String get trimester {
    final w = resolvedWeek;
    if (w <= 13) return 'First Trimester';
    if (w <= 27) return 'Second Trimester';
    return 'Third Trimester';
  }

  double get progress {
    if (estimatedDueDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final due = DateTime(
        estimatedDueDate!.year,
        estimatedDueDate!.month,
        estimatedDueDate!.day,
      );
      final elapsed = 280 - due.difference(today).inDays;
      return (elapsed / 280.0).clamp(0.0, 1.0);
    }
    return ((resolvedWeek - 1) * 7 / 280.0).clamp(0.0, 1.0);
  }

  int get progressPercent => (progress * 100).round();

  int? get daysRemaining {
    if (estimatedDueDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      estimatedDueDate!.year,
      estimatedDueDate!.month,
      estimatedDueDate!.day,
    );
    return due.difference(today).inDays;
  }

  factory PartnerPregnancyOverview.fromJson(Map<String, dynamic> json) {
    return PartnerPregnancyOverview(
      id: json['id'] as String? ?? '',
      pregnancyStartDate: DateTime.tryParse(
        json['pregnancyStartDate'] as String? ?? '',
      ),
      estimatedDueDate: DateTime.tryParse(
        json['estimatedDueDate'] as String? ?? '',
      ),
      pregnancyStatus: json['pregnancyStatus'] as String? ?? 'active',
      pregnancyWeek: (json['pregnancyWeek'] as num?)?.toInt(),
    );
  }
}

class PartnerAppointment {
  const PartnerAppointment({
    required this.id,
    required this.title,
    required this.appointmentType,
    required this.appointmentDate,
    this.appointmentTime,
    this.location,
    this.notes,
    this.status = 'scheduled',
  });

  final String id;
  final String title;
  final String appointmentType;
  final DateTime appointmentDate;
  final String? appointmentTime;
  final String? location;
  final String? notes;
  final String status;

  bool get isUpcoming {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final apptDay = DateTime(
      appointmentDate.year,
      appointmentDate.month,
      appointmentDate.day,
    );
    return status == 'scheduled' && !apptDay.isBefore(today);
  }

  bool get isMissed {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final apptDay = DateTime(
      appointmentDate.year,
      appointmentDate.month,
      appointmentDate.day,
    );
    return status == 'scheduled' && apptDay.isBefore(today);
  }

  factory PartnerAppointment.fromJson(Map<String, dynamic> json) {
    return PartnerAppointment(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Antenatal Visit',
      appointmentType: json['appointment_type'] as String? ?? 'antenatal',
      appointmentDate:
          DateTime.tryParse(json['appointment_date'] as String? ?? '') ??
          DateTime.now(),
      appointmentTime: json['appointment_time'] as String?,
      location: json['location'] as String?,
      notes: json['notes'] as String?,
      status: json['status'] as String? ?? 'scheduled',
    );
  }
}

class PartnerBloodPressureReading {
  const PartnerBloodPressureReading({
    required this.id,
    required this.systolic,
    required this.diastolic,
    required this.recordedAt,
  });

  final String id;
  final int systolic;
  final int diastolic;
  final DateTime recordedAt;

  String get category {
    if (systolic >= 140 || diastolic >= 90) return 'High';
    if (systolic >= 130 || diastolic >= 80) return 'Elevated';
    return 'Normal';
  }

  factory PartnerBloodPressureReading.fromJson(Map<String, dynamic> json) {
    return PartnerBloodPressureReading(
      id: json['id'] as String? ?? '',
      systolic: (json['systolic'] as num?)?.toInt() ?? 0,
      diastolic: (json['diastolic'] as num?)?.toInt() ?? 0,
      recordedAt:
          DateTime.tryParse(json['recorded_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class PartnerWeightReading {
  const PartnerWeightReading({
    required this.id,
    required this.value,
    required this.unit,
    required this.recordedAt,
  });

  final String id;
  final double value;
  final String unit;
  final DateTime recordedAt;

  factory PartnerWeightReading.fromJson(Map<String, dynamic> json) {
    return PartnerWeightReading(
      id: json['id'] as String? ?? '',
      value: double.tryParse('${json['value']}') ?? 0,
      unit: json['unit'] as String? ?? 'kg',
      recordedAt:
          DateTime.tryParse(json['recorded_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class PartnerBloodSugarReading {
  const PartnerBloodSugarReading({
    required this.id,
    required this.valueMgDl,
    required this.readingContext,
    required this.recordedAt,
  });

  final String id;
  final double valueMgDl;
  final String readingContext;
  final DateTime recordedAt;

  factory PartnerBloodSugarReading.fromJson(Map<String, dynamic> json) {
    return PartnerBloodSugarReading(
      id: json['id'] as String? ?? '',
      valueMgDl: double.tryParse('${json['value_mg_dl']}') ?? 0,
      readingContext: json['reading_context'] as String? ?? 'random',
      recordedAt:
          DateTime.tryParse(json['recorded_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class PartnerSymptomEntry {
  const PartnerSymptomEntry({
    required this.id,
    required this.symptoms,
    required this.recordedAt,
  });

  final String id;
  final List<String> symptoms;
  final DateTime recordedAt;

  factory PartnerSymptomEntry.fromJson(Map<String, dynamic> json) {
    return PartnerSymptomEntry(
      id: json['id'] as String? ?? '',
      symptoms: (json['symptoms'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      recordedAt:
          DateTime.tryParse(json['recorded_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class PartnerMoodEntry {
  const PartnerMoodEntry({
    required this.id,
    required this.mood,
    required this.recordedAt,
  });

  final String id;
  final String mood;
  final DateTime recordedAt;

  factory PartnerMoodEntry.fromJson(Map<String, dynamic> json) {
    return PartnerMoodEntry(
      id: json['id'] as String? ?? '',
      mood: json['mood'] as String? ?? '',
      recordedAt:
          DateTime.tryParse(json['recorded_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class PartnerHealthAlert {
  const PartnerHealthAlert({
    required this.severity,
    required this.title,
    required this.message,
  });

  final String severity;
  final String title;
  final String message;

  factory PartnerHealthAlert.fromJson(Map<String, dynamic> json) {
    return PartnerHealthAlert(
      severity: json['severity'] as String? ?? 'info',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class PartnerHealthSnapshot {
  const PartnerHealthSnapshot({
    this.bloodPressure,
    this.weight,
    this.bloodSugar,
    this.symptoms,
    this.mood,
    this.alerts,
    this.visitSummaries,
  });

  final List<PartnerBloodPressureReading>? bloodPressure;
  final List<PartnerWeightReading>? weight;
  final List<PartnerBloodSugarReading>? bloodSugar;
  final List<PartnerSymptomEntry>? symptoms;
  final List<PartnerMoodEntry>? mood;
  final List<PartnerHealthAlert>? alerts;
  final List<PartnerAppointment>? visitSummaries;

  factory PartnerHealthSnapshot.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PartnerHealthSnapshot();
    return PartnerHealthSnapshot(
      bloodPressure: (json['bloodPressure'] as List<dynamic>?)
          ?.map(
            (e) =>
                PartnerBloodPressureReading.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      weight: (json['weight'] as List<dynamic>?)
          ?.map((e) => PartnerWeightReading.fromJson(e as Map<String, dynamic>))
          .toList(),
      bloodSugar: (json['bloodSugar'] as List<dynamic>?)
          ?.map(
            (e) => PartnerBloodSugarReading.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      symptoms: (json['symptoms'] as List<dynamic>?)
          ?.map((e) => PartnerSymptomEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      mood: (json['mood'] as List<dynamic>?)
          ?.map((e) => PartnerMoodEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      alerts: (json['alerts'] as List<dynamic>?)
          ?.map((e) => PartnerHealthAlert.fromJson(e as Map<String, dynamic>))
          .toList(),
      visitSummaries: (json['visitSummaries'] as List<dynamic>?)
          ?.map((e) => PartnerAppointment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PartnerNotificationItem {
  const PartnerNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String category;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  factory PartnerNotificationItem.fromJson(Map<String, dynamic> json) {
    return PartnerNotificationItem(
      id: json['id'] as String? ?? '',
      category: json['category'] as String? ?? 'pregnancy_update',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      isRead: json['is_read'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class PartnerDashboardData {
  const PartnerDashboardData({
    required this.connected,
    this.link,
    this.pregnancyOverview,
    this.appointments,
    this.health = const PartnerHealthSnapshot(),
    this.notifications = const [],
    this.unreadNotificationCount = 0,
  });

  final bool connected;
  final PartnerLink? link;
  final PartnerPregnancyOverview? pregnancyOverview;
  final List<PartnerAppointment>? appointments;
  final PartnerHealthSnapshot health;
  final List<PartnerNotificationItem> notifications;
  final int unreadNotificationCount;

  factory PartnerDashboardData.fromJson(Map<String, dynamic> json) {
    return PartnerDashboardData(
      connected: json['connected'] as bool? ?? false,
      link: json['link'] != null
          ? PartnerLink.fromJson(json['link'] as Map<String, dynamic>)
          : null,
      pregnancyOverview: json['pregnancyOverview'] != null
          ? PartnerPregnancyOverview.fromJson(
              json['pregnancyOverview'] as Map<String, dynamic>,
            )
          : null,
      appointments: (json['appointments'] as List<dynamic>?)
          ?.map((e) => PartnerAppointment.fromJson(e as Map<String, dynamic>))
          .toList(),
      health: PartnerHealthSnapshot.fromJson(
        json['health'] as Map<String, dynamic>?,
      ),
      notifications: (json['notifications'] as List<dynamic>? ?? [])
          .map(
            (e) => PartnerNotificationItem.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      unreadNotificationCount:
          (json['unreadNotificationCount'] as num?)?.toInt() ?? 0,
    );
  }
}
