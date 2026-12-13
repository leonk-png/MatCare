import 'dart:convert';

import '../services/worker_api_client.dart';
import '../services/secure_local_preferences.dart';

/// Blood pressure measurement record.
class BloodPressureReading {
  final int systolic;
  final int diastolic;
  final DateTime recordedAt;

  const BloodPressureReading({
    required this.systolic,
    required this.diastolic,
    required this.recordedAt,
  });

  String get display => '$systolic/$diastolic mmHg';

  Map<String, dynamic> toJson() => {
    'systolic': systolic,
    'diastolic': diastolic,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory BloodPressureReading.fromJson(Map<String, dynamic> json) =>
      BloodPressureReading(
        systolic: json['systolic'] as int,
        diastolic: json['diastolic'] as int,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
      );
}

/// Recorded maternal weight entry.
class WeightReading {
  final double value;
  final String unit; // 'kg' or 'lb'
  final DateTime recordedAt;

  const WeightReading({
    required this.value,
    required this.unit,
    required this.recordedAt,
  });

  String get display => '${value.toStringAsFixed(1)} $unit';

  Map<String, dynamic> toJson() => {
    'value': value,
    'unit': unit,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory WeightReading.fromJson(Map<String, dynamic> json) => WeightReading(
    value: (json['value'] as num).toDouble(),
    unit: json['unit'] as String,
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );
}

/// Logged maternal mood entry.
class MoodReading {
  final String mood;
  final DateTime recordedAt;

  const MoodReading({required this.mood, required this.recordedAt});

  Map<String, dynamic> toJson() => {
    'mood': mood,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory MoodReading.fromJson(Map<String, dynamic> json) => MoodReading(
    mood: json['mood'] as String,
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );
}

/// Logged maternal symptoms.
class SymptomLog {
  final List<String> symptoms;
  final DateTime recordedAt;

  const SymptomLog({required this.symptoms, required this.recordedAt});

  Map<String, dynamic> toJson() => {
    'symptoms': symptoms,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory SymptomLog.fromJson(Map<String, dynamic> json) => SymptomLog(
    symptoms: List<String>.from(json['symptoms'] as List),
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );
}

/// Scheduled healthcare appointment.
class AppointmentItem {
  final String id;
  final String title;
  final String provider;
  final String facility;
  final DateTime dateTime;
  final String? notes;

  const AppointmentItem({
    required this.id,
    required this.title,
    required this.provider,
    required this.facility,
    required this.dateTime,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'provider': provider,
    'facility': facility,
    'dateTime': dateTime.toIso8601String(),
    'notes': notes,
  };

  factory AppointmentItem.fromJson(Map<String, dynamic> json) =>
      AppointmentItem(
        id: json['id'] as String,
        title: json['title'] as String,
        provider: json['provider'] as String,
        facility: json['facility'] as String,
        dateTime: DateTime.parse(json['dateTime'] as String),
        notes: json['notes'] as String?,
      );
}

/// A clinician contact owned by the signed-in patient account.
class DoctorContact {
  final String? id;
  final String name;
  final String phone;
  final String? clinicName;
  final String? email;
  final String? specialization;
  final String? location;
  final String? notes;
  final bool isPrimary;

  const DoctorContact({
    this.id,
    required this.name,
    required this.phone,
    this.clinicName,
    this.email,
    this.specialization,
    this.location,
    this.notes,
    this.isPrimary = false,
  });

  Map<String, Object?> toApiJson() => {
    'name': name,
    'phone': phone,
    'clinicName': clinicName,
    'email': email,
    'specialization': specialization,
    'location': location,
    'notes': notes,
  };

  /// Retained so previously stored on-device values remain readable during migration.
  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': phone,
    'clinicName': clinicName,
    'email': email,
    'specialization': specialization,
    'location': location,
    'notes': notes,
  };

  factory DoctorContact.fromJson(Map<String, dynamic> json) => DoctorContact(
    id: json['id'] as String?,
    name: json['name'] as String,
    phone: json['phone'] as String,
    clinicName: (json['clinic_name'] ?? json['clinicName']) as String?,
    email: json['email'] as String?,
    specialization: json['specialization'] as String?,
    location: json['location'] as String?,
    notes: json['notes'] as String?,
    isPrimary: json['is_primary'] == true || json['isPrimary'] == true,
  );
}

/// A private diary note written by the user.
class PregnancyDiaryEntry {
  final String id;
  final String text;
  final DateTime createdAt;

  const PregnancyDiaryEntry({
    required this.id,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PregnancyDiaryEntry.fromJson(Map<String, dynamic> json) =>
      PregnancyDiaryEntry(
        id: json['id'] as String,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// A compressed bump photo saved as base64 in encrypted local storage.
class BumpPhotoEntry {
  final String id;
  final String imageBase64;
  final String caption;
  final DateTime createdAt;

  const BumpPhotoEntry({
    required this.id,
    required this.imageBase64,
    required this.caption,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'imageBase64': imageBase64,
    'caption': caption,
    'createdAt': createdAt.toIso8601String(),
  };

  factory BumpPhotoEntry.fromJson(Map<String, dynamic> json) => BumpPhotoEntry(
    id: json['id'] as String,
    imageBase64: json['imageBase64'] as String,
    caption: json['caption'] as String? ?? '',
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class MedicationItem {
  final String id;
  final String name;
  final String dose;
  final String schedule;
  final bool takenToday;

  const MedicationItem({
    required this.id,
    required this.name,
    required this.dose,
    required this.schedule,
    this.takenToday = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dose': dose,
    'schedule': schedule,
    'takenToday': takenToday,
  };
  factory MedicationItem.fromJson(Map<String, dynamic> json) => MedicationItem(
    id: json['id'] as String,
    name: json['name'] as String,
    dose: json['dose'] as String,
    schedule: json['schedule'] as String,
    takenToday: json['takenToday'] as bool? ?? false,
  );
  MedicationItem copyWith({
    String? name,
    String? dose,
    String? schedule,
    bool? takenToday,
  }) => MedicationItem(
    id: id,
    name: name ?? this.name,
    dose: dose ?? this.dose,
    schedule: schedule ?? this.schedule,
    takenToday: takenToday ?? this.takenToday,
  );
}

/// Fetal kick counting session.
class KickCounterLog {
  final int count;
  final int? durationSeconds;
  final DateTime recordedAt;

  const KickCounterLog({
    required this.count,
    this.durationSeconds,
    required this.recordedAt,
  });

  Map<String, dynamic> toJson() => {
    'count': count,
    'durationSeconds': durationSeconds,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory KickCounterLog.fromJson(Map<String, dynamic> json) => KickCounterLog(
    count: json['count'] as int,
    durationSeconds: json['durationSeconds'] as int?,
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );
}

/// Contraction timing session log.
class ContractionLog {
  final int durationSeconds;
  final int? intervalSeconds;
  final DateTime recordedAt;

  const ContractionLog({
    required this.durationSeconds,
    this.intervalSeconds,
    required this.recordedAt,
  });

  String get durationDisplay => '${durationSeconds}s';
  String get intervalDisplay => intervalSeconds == null
      ? '--'
      : '${(intervalSeconds! / 60).toStringAsFixed(1)}m';

  Map<String, dynamic> toJson() => {
    'durationSeconds': durationSeconds,
    'intervalSeconds': intervalSeconds,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory ContractionLog.fromJson(Map<String, dynamic> json) => ContractionLog(
    durationSeconds: json['durationSeconds'] as int,
    intervalSeconds: json['intervalSeconds'] as int?,
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );
}

/// Daily wellness metrics (hydration & sleep).
class WellnessLog {
  final int waterGlasses;
  final double sleepHours;
  final DateTime date;

  const WellnessLog({
    this.waterGlasses = 0,
    this.sleepHours = 0,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'waterGlasses': waterGlasses,
    'sleepHours': sleepHours,
    'date': date.toIso8601String(),
  };

  factory WellnessLog.fromJson(Map<String, dynamic> json) => WellnessLog(
    waterGlasses: json['waterGlasses'] as int? ?? 0,
    sleepHours: (json['sleepHours'] as num?)?.toDouble() ?? 0,
    date: DateTime.parse(json['date'] as String),
  );

  WellnessLog copyWith({
    int? waterGlasses,
    double? sleepHours,
    DateTime? date,
  }) => WellnessLog(
    waterGlasses: waterGlasses ?? this.waterGlasses,
    sleepHours: sleepHours ?? this.sleepHours,
    date: date ?? this.date,
  );
}

/// Offline pending sync queue record.
class PendingSyncAction {
  final String id;
  final String endpoint;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  const PendingSyncAction({
    required this.id,
    required this.endpoint,
    required this.payload,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'endpoint': endpoint,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PendingSyncAction.fromJson(Map<String, dynamic> json) =>
      PendingSyncAction(
        id: json['id'] as String,
        endpoint: json['endpoint'] as String,
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Offline-first storage and sync service for maternal health measurements, vitals,
/// symptoms, appointments, and wellness records.
class MaternalHealthStorage {
  MaternalHealthStorage._();

  static int _syncActionSequence = 0;

  static const String _kKeyBp = 'matcare_health_bp';
  static const String _kKeyBpHistory = 'matcare_health_bp_history';
  static const String _kKeyWeight = 'matcare_health_weight';
  static const String _kKeyWeightHistory = 'matcare_health_weight_history';
  static const String _kKeyMood = 'matcare_health_mood';
  static const String _kKeyMoodHistory = 'matcare_health_mood_history';
  static const String _kKeySymptoms = 'matcare_health_symptoms';
  static const String _kKeySymptomsHistory = 'matcare_health_symptoms_history';
  static const String _kKeyAppointment = 'matcare_health_next_appointment';
  static const String _kKeyAppointments = 'matcare_health_appointments';
  static const String _kKeyRemoteAppointmentCache =
      'matcare_health_appointments_remote_cache';
  static const String _kKeyAppointmentTombstones =
      'matcare_health_appointment_tombstones';
  static const String _kKeyDoctorContact = 'matcare_health_doctor_contact';
  static const String _kKeyPregnancyDiary = 'matcare_pregnancy_diary';
  static const String _kKeyBumpGallery = 'matcare_bump_gallery';
  static const String _kKeyMedications = 'matcare_health_medications';
  static const String _kKeyDocumentReferences =
      'matcare_health_document_references';
  static const String _kKeyKickCount = 'matcare_health_kick_count';
  static const String _kKeyKickHistory = 'matcare_health_kick_history';
  static const String _kKeyContractionHistory =
      'matcare_health_contraction_history';
  static const String _kKeyWellness = 'matcare_health_wellness_today';
  static const String _kKeySyncQueue = 'matcare_health_sync_queue';

  static String _storageKey(String key) => key;

  static Future<DoctorContact?> getDoctorContact() async {
    final preferences = await SecureLocalPreferences.getInstance();
    final raw = await preferences.getString(_storageKey(_kKeyDoctorContact));
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? DoctorContact.fromJson(decoded)
          : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveDoctorContact(DoctorContact contact) async {
    final preferences = await SecureLocalPreferences.getInstance();
    await preferences.setString(
      _storageKey(_kKeyDoctorContact),
      jsonEncode(contact.toJson()),
    );
  }

  static Future<List<PregnancyDiaryEntry>> getPregnancyDiaryEntries() async {
    final preferences = await SecureLocalPreferences.getInstance();
    final raw = await preferences.getString(_storageKey(_kKeyPregnancyDiary));
    if (raw == null) return const [];
    try {
      final entries =
          (jsonDecode(raw) as List)
              .whereType<Map<String, dynamic>>()
              .map(PregnancyDiaryEntry.fromJson)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return entries;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> savePregnancyDiaryEntry(PregnancyDiaryEntry entry) async {
    final preferences = await SecureLocalPreferences.getInstance();
    final entries = await getPregnancyDiaryEntries();
    final index = entries.indexWhere((item) => item.id == entry.id);
    if (index >= 0) {
      entries[index] = entry;
    } else {
      entries.insert(0, entry);
    }
    await preferences.setString(
      _storageKey(_kKeyPregnancyDiary),
      jsonEncode(entries.map((item) => item.toJson()).toList()),
    );
  }

  static Future<void> deletePregnancyDiaryEntry(String id) async {
    final preferences = await SecureLocalPreferences.getInstance();
    final entries = await getPregnancyDiaryEntries()
      ..removeWhere((entry) => entry.id == id);
    await preferences.setString(
      _storageKey(_kKeyPregnancyDiary),
      jsonEncode(entries.map((item) => item.toJson()).toList()),
    );
  }

  static Future<List<BumpPhotoEntry>> getBumpPhotos() async {
    final preferences = await SecureLocalPreferences.getInstance();
    final raw = await preferences.getString(_storageKey(_kKeyBumpGallery));
    if (raw == null) return const [];
    try {
      final photos =
          (jsonDecode(raw) as List)
              .whereType<Map<String, dynamic>>()
              .map(BumpPhotoEntry.fromJson)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return photos;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveBumpPhoto(BumpPhotoEntry photo) async {
    final preferences = await SecureLocalPreferences.getInstance();
    final photos = await getBumpPhotos();
    photos.insert(0, photo);
    await preferences.setString(
      _storageKey(_kKeyBumpGallery),
      jsonEncode(photos.map((item) => item.toJson()).toList()),
    );
  }

  static Future<void> deleteBumpPhoto(String id) async {
    final preferences = await SecureLocalPreferences.getInstance();
    final photos = await getBumpPhotos()
      ..removeWhere((photo) => photo.id == id);
    await preferences.setString(
      _storageKey(_kKeyBumpGallery),
      jsonEncode(photos.map((item) => item.toJson()).toList()),
    );
  }

  static Future<void> _prependHistory(
    SecureLocalPreferences preferences,
    String key,
    Map<String, dynamic> record,
  ) async {
    await preferences.updateString(_storageKey(key), (raw) {
      List<dynamic> history = const [];
      if (raw != null) {
        try {
          history = jsonDecode(raw) as List<dynamic>;
        } catch (_) {
          // Start a clean history if the stored list is malformed.
        }
      }
      return jsonEncode(
        <Map<String, dynamic>>[
          record,
          ...history.whereType<Map<String, dynamic>>(),
        ].take(50).toList(),
      );
    });
  }

  static List<PendingSyncAction> _decodeSyncQueue(String? raw) {
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map(
            (item) => PendingSyncAction.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Sync Queue ─────────────────────────────────────────────────────────────

  static Future<void> queueSyncAction(
    String endpoint,
    Map<String, dynamic> payload,
  ) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final id =
        'sync_${DateTime.now().microsecondsSinceEpoch}_${_syncActionSequence++}';
    final action = PendingSyncAction(
      id: id,
      endpoint: endpoint,
      payload: payload,
      createdAt: DateTime.now(),
    );
    await prefs.updateString(_storageKey(_kKeySyncQueue), (raw) {
      return jsonEncode([
        ..._decodeSyncQueue(raw).map((item) => item.toJson()),
        action.toJson(),
      ]);
    });
  }

  static Future<List<PendingSyncAction>> getPendingSyncActions() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeySyncQueue));
    return _decodeSyncQueue(raw);
  }

  static Future<void> removeSyncAction(String id) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.updateString(_storageKey(_kKeySyncQueue), (raw) {
      return jsonEncode(
        _decodeSyncQueue(raw)
            .where((item) => item.id != id)
            .map((item) => item.toJson())
            .toList(),
      );
    });
  }

  static Future<int> syncAllPending(WorkerApiClient client) async {
    final queue = await getPendingSyncActions();
    if (queue.isEmpty) return 0;
    int synced = 0;
    for (final action in List<PendingSyncAction>.from(queue)) {
      try {
        await client.post(action.endpoint, action.payload, (data) => data);
        await removeSyncAction(action.id);
        synced++;
      } catch (e) {
        // Stop syncing on network or auth failure
        break;
      }
    }
    return synced;
  }

  // ── Blood Pressure ─────────────────────────────────────────────────────────

  static Future<BloodPressureReading?> getLatestBloodPressure() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyBp));
    if (raw == null) return null;
    try {
      return BloodPressureReading.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveBloodPressure(
    BloodPressureReading reading, {
    bool queueSync = true,
  }) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeyBp), jsonEncode(reading.toJson()));
    await _prependHistory(prefs, _kKeyBpHistory, reading.toJson());
    if (queueSync) {
      await queueSyncAction('/api/health/blood-pressure', {
        'systolic': reading.systolic,
        'diastolic': reading.diastolic,
      });
    }
  }

  static Future<List<BloodPressureReading>> getBloodPressureHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyBpHistory));
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map(
            (item) =>
                BloodPressureReading.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  // ── Weight ─────────────────────────────────────────────────────────────────

  static Future<WeightReading?> getLatestWeight() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyWeight));
    if (raw == null) return null;
    try {
      return WeightReading.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveWeight(
    WeightReading reading, {
    bool queueSync = true,
  }) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(
      _storageKey(_kKeyWeight),
      jsonEncode(reading.toJson()),
    );
    await _prependHistory(prefs, _kKeyWeightHistory, reading.toJson());
    if (queueSync) {
      await queueSyncAction('/api/health/weight', {
        'value': reading.value,
        'unit': reading.unit,
      });
    }
  }

  static Future<List<WeightReading>> getWeightHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyWeightHistory));
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => WeightReading.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  // ── Mood ───────────────────────────────────────────────────────────────────

  static Future<MoodReading?> getLatestMood() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyMood));
    if (raw == null) return null;
    try {
      return MoodReading.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveMood(
    MoodReading reading, {
    bool queueSync = true,
  }) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeyMood), jsonEncode(reading.toJson()));
    await _prependHistory(prefs, _kKeyMoodHistory, reading.toJson());
    if (queueSync) {
      await queueSyncAction('/api/health/mood', {'mood': reading.mood});
    }
  }

  static Future<List<MoodReading>> getMoodHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyMoodHistory));
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => MoodReading.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  // ── Symptoms ───────────────────────────────────────────────────────────────

  static Future<SymptomLog?> getTodaySymptoms() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeySymptoms));
    if (raw == null) return null;
    try {
      return SymptomLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveSymptoms(
    SymptomLog log, {
    bool queueSync = true,
  }) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeySymptoms), jsonEncode(log.toJson()));
    await _prependHistory(prefs, _kKeySymptomsHistory, log.toJson());
    if (queueSync) {
      await queueSyncAction('/api/health/symptoms', {'symptoms': log.symptoms});
    }
  }

  static Future<List<SymptomLog>> getSymptomHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeySymptomsHistory));
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => SymptomLog.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  // ── Fetal Movement / Kick Counter ──────────────────────────────────────────

  static Future<int> getKickCount() async {
    final prefs = await SecureLocalPreferences.getInstance();
    return await prefs.getInt(_storageKey(_kKeyKickCount)) ?? 0;
  }

  static Future<void> saveKickCount(int count) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setInt(
      _storageKey(_kKeyKickCount),
      count.clamp(0, 9999).toInt(),
    );
  }

  static Future<void> saveKickSession(
    KickCounterLog log, {
    bool queueSync = true,
  }) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setInt(_storageKey(_kKeyKickCount), log.count);
    await _prependHistory(prefs, _kKeyKickHistory, log.toJson());
    if (queueSync) {
      await queueSyncAction('/api/health/kicks', {
        'count': log.count,
        if (log.durationSeconds != null) 'durationSeconds': log.durationSeconds,
      });
    }
  }

  static Future<List<KickCounterLog>> getKickHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyKickHistory));
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => KickCounterLog.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  // ── Contraction Timer ──────────────────────────────────────────────────────

  static Future<void> saveContraction(
    ContractionLog log, {
    bool queueSync = true,
  }) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await _prependHistory(prefs, _kKeyContractionHistory, log.toJson());
    if (queueSync) {
      await queueSyncAction('/api/health/contractions', {
        'durationSeconds': log.durationSeconds,
        if (log.intervalSeconds != null) 'intervalSeconds': log.intervalSeconds,
      });
    }
  }

  static Future<List<ContractionLog>> getContractionHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyContractionHistory));
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => ContractionLog.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> clearContractionHistory() async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.remove(_storageKey(_kKeyContractionHistory));
  }

  // ── Daily Wellness (Water & Sleep) ─────────────────────────────────────────

  static Future<WellnessLog> getTodayWellnessLog() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyWellness));
    final now = DateTime.now();
    if (raw == null) return WellnessLog(date: now);
    try {
      final log = WellnessLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (log.date.year == now.year &&
          log.date.month == now.month &&
          log.date.day == now.day) {
        return log;
      }
      return WellnessLog(date: now);
    } catch (_) {
      return WellnessLog(date: now);
    }
  }

  static Future<void> saveWellnessLog(WellnessLog log) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeyWellness), jsonEncode(log.toJson()));
  }

  // ── Medications ────────────────────────────────────────────────────────────

  static Future<List<MedicationItem>> getMedications() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyMedications));
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => MedicationItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveMedications(List<MedicationItem> items) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(
      _storageKey(_kKeyMedications),
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  static Future<List<String>> getLocalDocumentReferences() async {
    final prefs = await SecureLocalPreferences.getInstance();
    return await prefs.getStringList(_storageKey(_kKeyDocumentReferences)) ??
        const [];
  }

  static Future<void> saveLocalDocumentReferences(
    List<String> references,
  ) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setStringList(
      _storageKey(_kKeyDocumentReferences),
      references
          .map((reference) => reference.trim())
          .where((reference) => reference.isNotEmpty)
          .toList(),
    );
  }

  // ── Appointments ───────────────────────────────────────────────────────────

  static Future<AppointmentItem?> getNextAppointment() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final appointments = await getAppointments();
    appointments.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming = appointments.where((item) {
      final date = item.dateTime;
      return !DateTime(date.year, date.month, date.day).isBefore(today);
    }).toList();
    final next = upcoming.isEmpty ? null : upcoming.first;
    if (next == null) {
      await prefs.remove(_storageKey(_kKeyAppointment));
      return null;
    }
    await prefs.setString(
      _storageKey(_kKeyAppointment),
      jsonEncode(next.toJson()),
    );
    return next;
  }

  static Future<void> saveAppointment(AppointmentItem appointment) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await _updateAppointmentTombstones(prefs, appointment.id, add: false);
    final appointments = await getAppointments();
    final index = appointments.indexWhere((item) => item.id == appointment.id);
    if (index >= 0) {
      appointments[index] = appointment;
    } else {
      appointments.add(appointment);
    }
    appointments.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    await prefs.setString(
      _storageKey(_kKeyAppointments),
      jsonEncode(appointments.map((item) => item.toJson()).toList()),
    );
    await getNextAppointment();
  }

  static Future<List<AppointmentItem>> getAppointments() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final raw = await prefs.getString(_storageKey(_kKeyAppointments));
    final remoteRaw = await prefs.getString(
      _storageKey(_kKeyRemoteAppointmentCache),
    );
    final tombstones = await _readAppointmentTombstones(prefs);
    var saved = _decodeAppointments(raw);
    if (raw == null) {
      final legacyRaw = await prefs.getString(_storageKey(_kKeyAppointment));
      if (legacyRaw != null) {
        try {
          saved = [
            AppointmentItem.fromJson(
              jsonDecode(legacyRaw) as Map<String, dynamic>,
            ),
          ];
        } catch (_) {
          saved = [];
        }
      }
    }
    final remote = _decodeAppointments(remoteRaw)
        .where((appointment) => !tombstones.contains(appointment.id));
    final merged = <AppointmentItem>[];
    final ids = <String>{};
    final fingerprints = <String>{};
    for (final appointment in [...saved, ...remote]) {
      final fingerprint = _appointmentFingerprint(appointment);
      if (ids.contains(appointment.id) || fingerprints.contains(fingerprint)) {
        continue;
      }
      ids.add(appointment.id);
      fingerprints.add(fingerprint);
      merged.add(appointment);
    }
    merged.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return merged;
  }

  static List<AppointmentItem> _decodeAppointments(String? raw) {
    if (raw == null) return [];
    try {
      final values = (jsonDecode(raw) as List)
          .map((item) => AppointmentItem.fromJson(item as Map<String, dynamic>))
          .toList();
      return values;
    } catch (_) {
      return [];
    }
  }

  static String _appointmentFingerprint(AppointmentItem appointment) {
    final date = appointment.dateTime;
    final provider = appointment.provider.trim().toLowerCase();
    return '${appointment.title.trim().toLowerCase()}|${date.year}-${date.month}-${date.day}|${appointment.facility.trim().toLowerCase()}|${provider.isEmpty ? 'antenatal' : provider}';
  }

  static Future<void> cacheRemoteAppointments(
    List<AppointmentItem> appointments,
  ) async {
    final prefs = await SecureLocalPreferences.getInstance();
    final tombstones = await _readAppointmentTombstones(prefs);
    final visible =
        appointments
            .where((appointment) => !tombstones.contains(appointment.id))
            .toList()
          ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final localAppointments = _decodeAppointments(
      await prefs.getString(_storageKey(_kKeyAppointments)),
    );
    var localChanged = false;
    for (var index = 0; index < localAppointments.length; index++) {
      final local = localAppointments[index];
      if (RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(local.id)) continue;
      AppointmentItem? match;
      for (final remote in visible) {
        if (_appointmentFingerprint(remote) == _appointmentFingerprint(local)) {
          match = remote;
          break;
        }
      }
      if (match == null) continue;
      localAppointments[index] = AppointmentItem(
        id: match.id,
        title: local.title,
        provider: local.provider,
        facility: local.facility,
        dateTime: local.dateTime,
        notes: local.notes,
      );
      localChanged = true;
    }
    if (localChanged) {
      await prefs.setString(
        _storageKey(_kKeyAppointments),
        jsonEncode(localAppointments.map((item) => item.toJson()).toList()),
      );
    }
    await prefs.setString(
      _storageKey(_kKeyRemoteAppointmentCache),
      jsonEncode(visible.map((item) => item.toJson()).toList()),
    );
  }

  static Future<Set<String>> _readAppointmentTombstones(
    SecureLocalPreferences prefs,
  ) async {
    final raw = await prefs.getString(_storageKey(_kKeyAppointmentTombstones));
    if (raw == null) return <String>{};
    try {
      return (jsonDecode(raw) as List).whereType<String>().toSet();
    } catch (_) {
      return <String>{};
    }
  }

  static Future<void> _updateAppointmentTombstones(
    SecureLocalPreferences prefs,
    String id, {
    required bool add,
  }) async {
    final ids = await _readAppointmentTombstones(prefs);
    if (add) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await prefs.setString(
      _storageKey(_kKeyAppointmentTombstones),
      jsonEncode(ids.toList()),
    );
  }

  static Future<void> deleteAppointment(String id) async {
    final prefs = await SecureLocalPreferences.getInstance();
    await _updateAppointmentTombstones(prefs, id, add: true);
    final appointments = await getAppointments();
    appointments.removeWhere((item) => item.id == id);
    await prefs.setString(
      _storageKey(_kKeyAppointments),
      jsonEncode(appointments.map((item) => item.toJson()).toList()),
    );
    final cached = _decodeAppointments(
      await prefs.getString(_storageKey(_kKeyRemoteAppointmentCache)),
    )..removeWhere((appointment) => appointment.id == id);
    await prefs.setString(
      _storageKey(_kKeyRemoteAppointmentCache),
      jsonEncode(cached.map((item) => item.toJson()).toList()),
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming = appointments.where((item) {
      final date = item.dateTime;
      return !DateTime(date.year, date.month, date.day).isBefore(today);
    }).toList();
    final next = upcoming.isEmpty ? null : upcoming.first;
    if (next == null) {
      await prefs.remove(_storageKey(_kKeyAppointment));
    } else {
      await prefs.setString(
        _storageKey(_kKeyAppointment),
        jsonEncode(next.toJson()),
      );
    }
  }

  static Future<int> getUnreadNotificationCount() async {
    return 0;
  }
}
