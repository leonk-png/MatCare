/// Represents a comprehensive, evidence-informed birth plan with preferences
/// spanning labor, pain relief, delivery, newborn care, and emergency scenarios.
class BirthPlan {
  final String motherName;
  final String? partnerOrSupport;
  final String? providerName;
  final String? facilityName;
  final String? estimatedDueDate;
  final String? bloodType;
  final bool? isGbsPositive;

  // 1. Labor & Environment
  final String birthSetting; // 'hospital', 'birth_center', 'home'
  final List<String> atmospherePreferences; // 'dim_lights', 'play_music', 'wear_own_clothes', 'essential_oils'
  final List<String> mobilityPreferences; // 'walking', 'birthing_ball', 'shower_tub', 'free_movement'
  final String fetalMonitoring; // 'intermittent', 'continuous', 'flexible'
  final bool allowStudentObservers;
  final bool photographyAllowed;

  // 2. Pain Management
  final String painPhilosophy; // 'unmedicated', 'open_minded', 'epidural_preferred'
  final List<String> comfortTechniques; // 'breathing', 'massage', 'hydrotherapy', 'hot_cold_packs', 'tens_machine'
  final List<String> medicalPainRelief; // 'nitrous_oxide', 'iv_pain_meds', 'epidural_on_request', 'epidural_early'

  // 3. Delivery & Pushing
  final List<String> pushingPositions; // 'instinctive', 'squatting', 'hands_and_knees', 'side_lying', 'birthing_stool'
  final String pushingStyle; // 'spontaneous', 'coached'
  final bool perinealSupport; // Warm compresses & massage
  final String episiotomyPreference; // 'avoid_unless_emergency', 'doctor_discretion'
  final bool mirrorForCrowning;
  final bool touchHeadCrowning;
  final String cordClamping; // 'delayed_pulsating', 'delayed_60s', 'immediate'
  final String cordCutBy; // 'partner', 'mother', 'clinician'

  // 4. Newborn Immediate Care ("Golden Hour")
  final bool immediateSkinToSkin; // Undisturbed 1st hour
  final String firstFeedingChoice; // 'breastfeeding_immediate', 'formula', 'donor_milk'
  final String vitaminKPreference; // 'injection', 'oral', 'decline'
  final String eyeOintmentPreference; // 'standard', 'delay_one_hour', 'decline'
  final String hepBPreference; // 'at_birth', 'pediatrician_visit', 'decline'
  final String newbornBathTiming; // 'delay_24h_plus', 'delay_12h', 'standard'
  final bool roomingIn247;
  final bool noPacifiersOrFormulaWithoutConsent;

  // 5. Unexpected / Cesarean Preferences
  final bool partnerInOperatingRoom;
  final bool clearOrLoweredDrape;
  final bool skinToSkinInOrIfStable;
  final bool gentleCesareanTechniques;

  // 6. Additional Notes
  final String specialWishes;
  final DateTime updatedAt;

  const BirthPlan({
    this.motherName = '',
    this.partnerOrSupport,
    this.providerName,
    this.facilityName,
    this.estimatedDueDate,
    this.bloodType,
    this.isGbsPositive,
    this.birthSetting = 'hospital',
    this.atmospherePreferences = const ['dim_lights', 'play_music', 'wear_own_clothes'],
    this.mobilityPreferences = const ['walking', 'birthing_ball', 'free_movement', 'shower_tub'],
    this.fetalMonitoring = 'intermittent',
    this.allowStudentObservers = true,
    this.photographyAllowed = true,
    this.painPhilosophy = 'open_minded',
    this.comfortTechniques = const ['breathing', 'massage', 'hydrotherapy'],
    this.medicalPainRelief = const ['nitrous_oxide', 'epidural_on_request'],
    this.pushingPositions = const ['instinctive', 'hands_and_knees', 'side_lying'],
    this.pushingStyle = 'spontaneous',
    this.perinealSupport = true,
    this.episiotomyPreference = 'avoid_unless_emergency',
    this.mirrorForCrowning = false,
    this.touchHeadCrowning = true,
    this.cordClamping = 'delayed_pulsating',
    this.cordCutBy = 'partner',
    this.immediateSkinToSkin = true,
    this.firstFeedingChoice = 'breastfeeding_immediate',
    this.vitaminKPreference = 'injection',
    this.eyeOintmentPreference = 'delay_one_hour',
    this.hepBPreference = 'at_birth',
    this.newbornBathTiming = 'delay_24h_plus',
    this.roomingIn247 = true,
    this.noPacifiersOrFormulaWithoutConsent = true,
    this.partnerInOperatingRoom = true,
    this.clearOrLoweredDrape = true,
    this.skinToSkinInOrIfStable = true,
    this.gentleCesareanTechniques = true,
    this.specialWishes = '',
    required this.updatedAt,
  });

  /// Factory creating default evidence-informed birth preferences
  factory BirthPlan.defaults() => BirthPlan(
        updatedAt: DateTime.now(),
      );

  BirthPlan copyWith({
    String? motherName,
    String? partnerOrSupport,
    String? providerName,
    String? facilityName,
    String? estimatedDueDate,
    String? bloodType,
    bool? isGbsPositive,
    String? birthSetting,
    List<String>? atmospherePreferences,
    List<String>? mobilityPreferences,
    String? fetalMonitoring,
    bool? allowStudentObservers,
    bool? photographyAllowed,
    String? painPhilosophy,
    List<String>? comfortTechniques,
    List<String>? medicalPainRelief,
    List<String>? pushingPositions,
    String? pushingStyle,
    bool? perinealSupport,
    String? episiotomyPreference,
    bool? mirrorForCrowning,
    bool? touchHeadCrowning,
    String? cordClamping,
    String? cordCutBy,
    bool? immediateSkinToSkin,
    String? firstFeedingChoice,
    String? vitaminKPreference,
    String? eyeOintmentPreference,
    String? hepBPreference,
    String? newbornBathTiming,
    bool? roomingIn247,
    bool? noPacifiersOrFormulaWithoutConsent,
    bool? partnerInOperatingRoom,
    bool? clearOrLoweredDrape,
    bool? skinToSkinInOrIfStable,
    bool? gentleCesareanTechniques,
    String? specialWishes,
    DateTime? updatedAt,
  }) {
    return BirthPlan(
      motherName: motherName ?? this.motherName,
      partnerOrSupport: partnerOrSupport ?? this.partnerOrSupport,
      providerName: providerName ?? this.providerName,
      facilityName: facilityName ?? this.facilityName,
      estimatedDueDate: estimatedDueDate ?? this.estimatedDueDate,
      bloodType: bloodType ?? this.bloodType,
      isGbsPositive: isGbsPositive ?? this.isGbsPositive,
      birthSetting: birthSetting ?? this.birthSetting,
      atmospherePreferences: atmospherePreferences ?? this.atmospherePreferences,
      mobilityPreferences: mobilityPreferences ?? this.mobilityPreferences,
      fetalMonitoring: fetalMonitoring ?? this.fetalMonitoring,
      allowStudentObservers: allowStudentObservers ?? this.allowStudentObservers,
      photographyAllowed: photographyAllowed ?? this.photographyAllowed,
      painPhilosophy: painPhilosophy ?? this.painPhilosophy,
      comfortTechniques: comfortTechniques ?? this.comfortTechniques,
      medicalPainRelief: medicalPainRelief ?? this.medicalPainRelief,
      pushingPositions: pushingPositions ?? this.pushingPositions,
      pushingStyle: pushingStyle ?? this.pushingStyle,
      perinealSupport: perinealSupport ?? this.perinealSupport,
      episiotomyPreference: episiotomyPreference ?? this.episiotomyPreference,
      mirrorForCrowning: mirrorForCrowning ?? this.mirrorForCrowning,
      touchHeadCrowning: touchHeadCrowning ?? this.touchHeadCrowning,
      cordClamping: cordClamping ?? this.cordClamping,
      cordCutBy: cordCutBy ?? this.cordCutBy,
      immediateSkinToSkin: immediateSkinToSkin ?? this.immediateSkinToSkin,
      firstFeedingChoice: firstFeedingChoice ?? this.firstFeedingChoice,
      vitaminKPreference: vitaminKPreference ?? this.vitaminKPreference,
      eyeOintmentPreference: eyeOintmentPreference ?? this.eyeOintmentPreference,
      hepBPreference: hepBPreference ?? this.hepBPreference,
      newbornBathTiming: newbornBathTiming ?? this.newbornBathTiming,
      roomingIn247: roomingIn247 ?? this.roomingIn247,
      noPacifiersOrFormulaWithoutConsent: noPacifiersOrFormulaWithoutConsent ?? this.noPacifiersOrFormulaWithoutConsent,
      partnerInOperatingRoom: partnerInOperatingRoom ?? this.partnerInOperatingRoom,
      clearOrLoweredDrape: clearOrLoweredDrape ?? this.clearOrLoweredDrape,
      skinToSkinInOrIfStable: skinToSkinInOrIfStable ?? this.skinToSkinInOrIfStable,
      gentleCesareanTechniques: gentleCesareanTechniques ?? this.gentleCesareanTechniques,
      specialWishes: specialWishes ?? this.specialWishes,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'motherName': motherName,
        'partnerOrSupport': partnerOrSupport,
        'providerName': providerName,
        'facilityName': facilityName,
        'estimatedDueDate': estimatedDueDate,
        'bloodType': bloodType,
        'isGbsPositive': isGbsPositive,
        'birthSetting': birthSetting,
        'atmospherePreferences': atmospherePreferences,
        'mobilityPreferences': mobilityPreferences,
        'fetalMonitoring': fetalMonitoring,
        'allowStudentObservers': allowStudentObservers,
        'photographyAllowed': photographyAllowed,
        'painPhilosophy': painPhilosophy,
        'comfortTechniques': comfortTechniques,
        'medicalPainRelief': medicalPainRelief,
        'pushingPositions': pushingPositions,
        'pushingStyle': pushingStyle,
        'perinealSupport': perinealSupport,
        'episiotomyPreference': episiotomyPreference,
        'mirrorForCrowning': mirrorForCrowning,
        'touchHeadCrowning': touchHeadCrowning,
        'cordClamping': cordClamping,
        'cordCutBy': cordCutBy,
        'immediateSkinToSkin': immediateSkinToSkin,
        'firstFeedingChoice': firstFeedingChoice,
        'vitaminKPreference': vitaminKPreference,
        'eyeOintmentPreference': eyeOintmentPreference,
        'hepBPreference': hepBPreference,
        'newbornBathTiming': newbornBathTiming,
        'roomingIn247': roomingIn247,
        'noPacifiersOrFormulaWithoutConsent': noPacifiersOrFormulaWithoutConsent,
        'partnerInOperatingRoom': partnerInOperatingRoom,
        'clearOrLoweredDrape': clearOrLoweredDrape,
        'skinToSkinInOrIfStable': skinToSkinInOrIfStable,
        'gentleCesareanTechniques': gentleCesareanTechniques,
        'specialWishes': specialWishes,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BirthPlan.fromJson(Map<String, dynamic> json) => BirthPlan(
        motherName: json['motherName'] as String? ?? '',
        partnerOrSupport: json['partnerOrSupport'] as String?,
        providerName: json['providerName'] as String?,
        facilityName: json['facilityName'] as String?,
        estimatedDueDate: json['estimatedDueDate'] as String?,
        bloodType: json['bloodType'] as String?,
        isGbsPositive: json['isGbsPositive'] as bool?,
        birthSetting: json['birthSetting'] as String? ?? 'hospital',
        atmospherePreferences: (json['atmospherePreferences'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
            const ['dim_lights', 'play_music'],
        mobilityPreferences: (json['mobilityPreferences'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
            const ['walking', 'birthing_ball'],
        fetalMonitoring: json['fetalMonitoring'] as String? ?? 'intermittent',
        allowStudentObservers: json['allowStudentObservers'] as bool? ?? true,
        photographyAllowed: json['photographyAllowed'] as bool? ?? true,
        painPhilosophy: json['painPhilosophy'] as String? ?? 'open_minded',
        comfortTechniques: (json['comfortTechniques'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
            const ['breathing', 'massage'],
        medicalPainRelief: (json['medicalPainRelief'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
            const ['nitrous_oxide', 'epidural_on_request'],
        pushingPositions: (json['pushingPositions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
            const ['instinctive', 'hands_and_knees'],
        pushingStyle: json['pushingStyle'] as String? ?? 'spontaneous',
        perinealSupport: json['perinealSupport'] as bool? ?? true,
        episiotomyPreference: json['episiotomyPreference'] as String? ?? 'avoid_unless_emergency',
        mirrorForCrowning: json['mirrorForCrowning'] as bool? ?? false,
        touchHeadCrowning: json['touchHeadCrowning'] as bool? ?? true,
        cordClamping: json['cordClamping'] as String? ?? 'delayed_pulsating',
        cordCutBy: json['cordCutBy'] as String? ?? 'partner',
        immediateSkinToSkin: json['immediateSkinToSkin'] as bool? ?? true,
        firstFeedingChoice: json['firstFeedingChoice'] as String? ?? 'breastfeeding_immediate',
        vitaminKPreference: json['vitaminKPreference'] as String? ?? 'injection',
        eyeOintmentPreference: json['eyeOintmentPreference'] as String? ?? 'delay_one_hour',
        hepBPreference: json['hepBPreference'] as String? ?? 'at_birth',
        newbornBathTiming: json['newbornBathTiming'] as String? ?? 'delay_24h_plus',
        roomingIn247: json['roomingIn247'] as bool? ?? true,
        noPacifiersOrFormulaWithoutConsent: json['noPacifiersOrFormulaWithoutConsent'] as bool? ?? true,
        partnerInOperatingRoom: json['partnerInOperatingRoom'] as bool? ?? true,
        clearOrLoweredDrape: json['clearOrLoweredDrape'] as bool? ?? true,
        skinToSkinInOrIfStable: json['skinToSkinInOrIfStable'] as bool? ?? true,
        gentleCesareanTechniques: json['gentleCesareanTechniques'] as bool? ?? true,
        specialWishes: json['specialWishes'] as String? ?? '',
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );
}

/// Helper labels for human-friendly display
class BirthPlanLabels {
  BirthPlanLabels._();

  static String birthSetting(String key) => switch (key) {
        'hospital' => 'Hospital L&D',
        'birth_center' => 'Birth Center',
        'home' => 'Home Birth',
        _ => key,
      };

  static String atmosphere(String key) => switch (key) {
        'dim_lights' => 'Dim Lighting',
        'play_music' => 'Personal Playlist/Music',
        'wear_own_clothes' => 'Wear Own Clothes/Gown',
        'essential_oils' => 'Aromatherapy / Diffuser',
        _ => key,
      };

  static String mobility(String key) => switch (key) {
        'walking' => 'Walking & Movement',
        'birthing_ball' => 'Birthing / Peanut Ball',
        'shower_tub' => 'Laboring in Shower/Tub',
        'free_movement' => 'Freedom to Change Positions',
        _ => key,
      };

  static String fetalMonitoring(String key) => switch (key) {
        'intermittent' => 'Intermittent Auscultation (if low-risk)',
        'continuous' => 'Continuous Electronic Monitoring',
        'flexible' => 'Flexible / Wireless Telemetry',
        _ => key,
      };

  static String painPhilosophy(String key) => switch (key) {
        'unmedicated' => 'Natural / Unmedicated Preferred',
        'open_minded' => 'Open-Minded / Take it Step-by-Step',
        'epidural_preferred' => 'Epidural Planned Early',
        _ => key,
      };

  static String comfort(String key) => switch (key) {
        'breathing' => 'Guided Breathing Techniques',
        'massage' => 'Counter-Pressure & Massage',
        'hydrotherapy' => 'Warm Water / Hydrotherapy',
        'hot_cold_packs' => 'Hot & Cold Compresses',
        'tens_machine' => 'TENS Machine',
        _ => key,
      };

  static String medicalPain(String key) => switch (key) {
        'nitrous_oxide' => 'Nitrous Oxide (Gas & Air)',
        'iv_pain_meds' => 'IV Pain Medication',
        'epidural_on_request' => 'Epidural Upon Request',
        'epidural_early' => 'Epidural as Early as Possible',
        _ => key,
      };

  static String pushingPosition(String key) => switch (key) {
        'instinctive' => 'Instinctive / Upright Choice',
        'squatting' => 'Squatting / Squat Bar',
        'hands_and_knees' => 'Hands and Knees',
        'side_lying' => 'Side-Lying with Peanut Ball',
        'birthing_stool' => 'Birthing Stool',
        _ => key,
      };

  static String cordClamping(String key) => switch (key) {
        'delayed_pulsating' => 'Delayed until Cord Stops Pulsating',
        'delayed_60s' => 'Delayed at least 60 seconds (WHO standard)',
        'immediate' => 'Immediate Clamping',
        _ => key,
      };

  static String cordCutBy(String key) => switch (key) {
        'partner' => 'Partner / Support Person',
        'mother' => 'Mother',
        'clinician' => 'Doctor / Midwife',
        _ => key,
      };

  static String firstFeeding(String key) => switch (key) {
        'breastfeeding_immediate' => 'Immediate Breastfeeding Support',
        'formula' => 'Formula Feeding',
        'donor_milk' => 'Donor Milk Preference',
        _ => key,
      };

  static String procedurePreference(String key) => switch (key) {
        'injection' => 'Standard Intramuscular Injection',
        'oral' => 'Oral Dosing (if available)',
        'delay_one_hour' => 'Delay 1 Hour for Bonding',
        'standard' => 'Administer Standard Schedule',
        'at_birth' => 'Administer Before Hospital Discharge',
        'pediatrician_visit' => 'Defer to 1st Pediatrician Visit',
        'delay_24h_plus' => 'Delay 24+ Hours (Absorb Vernix)',
        'delay_12h' => 'Delay at least 12 Hours',
        'decline' => 'Decline (Discuss with Provider)',
        _ => key,
      };
}
