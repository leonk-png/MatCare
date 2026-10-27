/// Pregnancy dating method chosen by the user.
enum PregnancyDateMethod { dueDate, week, lmp }

/// User's blood type selection.
enum BloodType {
  aPositive,
  aNegative,
  bPositive,
  bNegative,
  abPositive,
  abNegative,
  oPositive,
  oNegative,
  unknown,
}

extension BloodTypeLabel on BloodType {
  String get display {
    switch (this) {
      case BloodType.aPositive:
        return 'A+';
      case BloodType.aNegative:
        return 'A−';
      case BloodType.bPositive:
        return 'B+';
      case BloodType.bNegative:
        return 'B−';
      case BloodType.abPositive:
        return 'AB+';
      case BloodType.abNegative:
        return 'AB−';
      case BloodType.oPositive:
        return 'O+';
      case BloodType.oNegative:
        return 'O−';
      case BloodType.unknown:
        return 'Unknown';
    }
  }
}

/// Pre-defined pre-existing conditions.
enum PreExistingCondition {
  gestationalDiabetes,
  hypertension,
  anaemia,
  thyroidDisorder,
  asthma,
  heartCondition,
  none,
}

extension ConditionLabel on PreExistingCondition {
  String get display {
    switch (this) {
      case PreExistingCondition.gestationalDiabetes:
        return 'Gestational diabetes';
      case PreExistingCondition.hypertension:
        return 'Hypertension';
      case PreExistingCondition.anaemia:
        return 'Anaemia';
      case PreExistingCondition.thyroidDisorder:
        return 'Thyroid disorder';
      case PreExistingCondition.asthma:
        return 'Asthma';
      case PreExistingCondition.heartCondition:
        return 'Heart condition';
      case PreExistingCondition.none:
        return 'None';
    }
  }
}

/// Notification preference keys.
enum NotificationPreference {
  dailyCheckin,
  appointmentReminders,
  kickCounter,
  medicationReminders,
  weeklyBabyUpdates,
  communityActivity,
}

extension NotificationLabel on NotificationPreference {
  String get display {
    switch (this) {
      case NotificationPreference.dailyCheckin:
        return 'Daily check-in reminders';
      case NotificationPreference.appointmentReminders:
        return 'Appointment reminders';
      case NotificationPreference.kickCounter:
        return 'Kick counter alerts';
      case NotificationPreference.medicationReminders:
        return 'Medication reminders';
      case NotificationPreference.weeklyBabyUpdates:
        return 'Weekly baby updates';
      case NotificationPreference.communityActivity:
        return 'Community activity';
    }
  }
}

/// Distinguishes user-provided data from skipped / unknown entries.
enum DataProvenance { provided, skipped, unknown }

/// The complete maternal health profile collected during onboarding.
///
/// All fields are nullable. [DataProvenance] fields track whether the user
/// actively provided, explicitly skipped, or left information unknown.
class MaternalProfile {
  // ── Pregnancy timeline ──
  final PregnancyDateMethod? pregnancyDateMethod;
  final DateTime? dueDate;
  final DateTime? lastMenstrualPeriod;
  final int? pregnancyWeekNumber;
  final DataProvenance pregnancyTimelineProvenance;

  // ── Conditions ──
  final Set<PreExistingCondition> conditions;
  final String? otherConditionDetail;
  final DataProvenance conditionsProvenance;

  // ── Allergies ──
  /// null = not yet answered; empty string = user confirmed none.
  final String? allergiesText;
  final DataProvenance allergiesProvenance;

  // ── Height ──
  final double? heightCm;
  final bool preferHeightInFeet;
  final DataProvenance heightProvenance;

  // ── Weight ──
  final double? prePregnancyWeightKg;
  final bool preferWeightInLbs;
  final DataProvenance weightProvenance;

  // ── Blood type ──
  final BloodType? bloodType;
  final DataProvenance bloodTypeProvenance;

  // ── Emergency contact ──
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactRelationship;
  final DataProvenance emergencyContactProvenance;

  // ── Notification preferences ──
  final Set<NotificationPreference> enabledNotifications;
  final DataProvenance notificationProvenance;

  // ── User identity ──
  final String? userName;

  // ── Meta ──
  final bool onboardingComplete;

  const MaternalProfile({
    this.userName,
    this.pregnancyDateMethod,
    this.dueDate,
    this.lastMenstrualPeriod,
    this.pregnancyWeekNumber,
    this.pregnancyTimelineProvenance = DataProvenance.skipped,
    this.conditions = const {},
    this.otherConditionDetail,
    this.conditionsProvenance = DataProvenance.skipped,
    this.allergiesText,
    this.allergiesProvenance = DataProvenance.skipped,
    this.heightCm,
    this.preferHeightInFeet = false,
    this.heightProvenance = DataProvenance.skipped,
    this.prePregnancyWeightKg,
    this.preferWeightInLbs = false,
    this.weightProvenance = DataProvenance.skipped,
    this.bloodType,
    this.bloodTypeProvenance = DataProvenance.skipped,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.emergencyContactRelationship,
    this.emergencyContactProvenance = DataProvenance.skipped,
    this.enabledNotifications = const {},
    this.notificationProvenance = DataProvenance.skipped,
    this.onboardingComplete = false,
  });

  MaternalProfile copyWith({
    String? userName,
    PregnancyDateMethod? pregnancyDateMethod,
    DateTime? dueDate,
    DateTime? lastMenstrualPeriod,
    int? pregnancyWeekNumber,
    DataProvenance? pregnancyTimelineProvenance,
    Set<PreExistingCondition>? conditions,
    String? otherConditionDetail,
    DataProvenance? conditionsProvenance,
    String? allergiesText,
    DataProvenance? allergiesProvenance,
    double? heightCm,
    bool? preferHeightInFeet,
    DataProvenance? heightProvenance,
    double? prePregnancyWeightKg,
    bool? preferWeightInLbs,
    DataProvenance? weightProvenance,
    BloodType? bloodType,
    DataProvenance? bloodTypeProvenance,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? emergencyContactRelationship,
    DataProvenance? emergencyContactProvenance,
    Set<NotificationPreference>? enabledNotifications,
    DataProvenance? notificationProvenance,
    bool? onboardingComplete,
  }) {
    return MaternalProfile(
      userName: userName ?? this.userName,
      pregnancyDateMethod:
          pregnancyDateMethod ?? this.pregnancyDateMethod,
      dueDate: dueDate ?? this.dueDate,
      lastMenstrualPeriod: lastMenstrualPeriod ?? this.lastMenstrualPeriod,
      pregnancyWeekNumber:
          pregnancyWeekNumber ?? this.pregnancyWeekNumber,
      pregnancyTimelineProvenance:
          pregnancyTimelineProvenance ?? this.pregnancyTimelineProvenance,
      conditions: conditions ?? this.conditions,
      otherConditionDetail:
          otherConditionDetail ?? this.otherConditionDetail,
      conditionsProvenance:
          conditionsProvenance ?? this.conditionsProvenance,
      allergiesText: allergiesText ?? this.allergiesText,
      allergiesProvenance:
          allergiesProvenance ?? this.allergiesProvenance,
      heightCm: heightCm ?? this.heightCm,
      preferHeightInFeet: preferHeightInFeet ?? this.preferHeightInFeet,
      heightProvenance: heightProvenance ?? this.heightProvenance,
      prePregnancyWeightKg:
          prePregnancyWeightKg ?? this.prePregnancyWeightKg,
      preferWeightInLbs: preferWeightInLbs ?? this.preferWeightInLbs,
      weightProvenance: weightProvenance ?? this.weightProvenance,
      bloodType: bloodType ?? this.bloodType,
      bloodTypeProvenance:
          bloodTypeProvenance ?? this.bloodTypeProvenance,
      emergencyContactName:
          emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      emergencyContactRelationship:
          emergencyContactRelationship ?? this.emergencyContactRelationship,
      emergencyContactProvenance:
          emergencyContactProvenance ?? this.emergencyContactProvenance,
      enabledNotifications:
          enabledNotifications ?? this.enabledNotifications,
      notificationProvenance:
          notificationProvenance ?? this.notificationProvenance,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    );
  }

  /// Default notification preferences as specified in the design.
  static Set<NotificationPreference> get defaultNotifications => {
        NotificationPreference.appointmentReminders,
        NotificationPreference.weeklyBabyUpdates,
      };

  /// Returns an empty profile with default notification preferences pre-set.
  factory MaternalProfile.initial() => MaternalProfile(
        enabledNotifications: defaultNotifications,
        notificationProvenance: DataProvenance.skipped,
      );
}
