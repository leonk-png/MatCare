import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';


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

class MedicationItem {
  final String id;
  final String name;
  final String dose;
  final String schedule;
  final bool takenToday;

  const MedicationItem({required this.id, required this.name, required this.dose, required this.schedule, this.takenToday = false});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'dose': dose, 'schedule': schedule, 'takenToday': takenToday};
  factory MedicationItem.fromJson(Map<String, dynamic> json) => MedicationItem(
    id: json['id'] as String, name: json['name'] as String,
    dose: json['dose'] as String, schedule: json['schedule'] as String,
    takenToday: json['takenToday'] as bool? ?? false,
  );
  MedicationItem copyWith({String? name, String? dose, String? schedule, bool? takenToday}) => MedicationItem(
    id: id, name: name ?? this.name, dose: dose ?? this.dose,
    schedule: schedule ?? this.schedule, takenToday: takenToday ?? this.takenToday,
  );
}

/// Storage service for maternal health measurements, mood, symptoms, and appointments.
class MaternalHealthStorage {
  MaternalHealthStorage._();

  static const String _kKeyBp = 'matcare_health_bp';
  static const String _kKeyWeight = 'matcare_health_weight';
  static const String _kKeyMood = 'matcare_health_mood';
  static const String _kKeySymptoms = 'matcare_health_symptoms';
  static const String _kKeyAppointment = 'matcare_health_next_appointment';
  static const String _kKeyAppointments = 'matcare_health_appointments';
  static const String _kKeyBpHistory = 'matcare_health_bp_history';
  static const String _kKeyMedications = 'matcare_health_medications';
  static const String _kKeyKickCount = 'matcare_health_kick_count';

  static Future<int> getKickCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_storageKey(_kKeyKickCount)) ?? 0;
  }

  static Future<void> saveKickCount(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_storageKey(_kKeyKickCount), count.clamp(0, 9999).toInt());
  }

  static Future<List<MedicationItem>> getMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeyMedications));
    if (raw == null) {
      return const [
        MedicationItem(id: 'ifas', name: 'Iron + folic acid (IFAS)', dose: '1 tablet', schedule: 'After breakfast'),
        MedicationItem(id: 'prenatal', name: 'Prenatal supplement', dose: 'As prescribed', schedule: '8:00 PM'),
      ];
    }
    try { return (jsonDecode(raw) as List).map((item) => MedicationItem.fromJson(item as Map<String, dynamic>)).toList(); }
    catch (_) { return const []; }
  }

  static Future<void> saveMedications(List<MedicationItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeyMedications), jsonEncode(items.map((item) => item.toJson()).toList()));
  }

  static String _storageKey(String key) => key;

  static Future<BloodPressureReading?> getLatestBloodPressure() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeyBp));
    if (raw == null) return null;
    try {
      return BloodPressureReading.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveBloodPressure(BloodPressureReading reading) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeyBp), jsonEncode(reading.toJson()));
    final history = await getBloodPressureHistory();
    await prefs.setString(
      _storageKey(_kKeyBpHistory),
      jsonEncode(
        <Map<String, dynamic>>[
          reading.toJson(),
          ...history.map((e) => e.toJson()),
        ].take(50).toList(),
      ),
    );
  }

  /// Most recent readings first. Corrupt data is safely treated as empty.
  static Future<List<BloodPressureReading>> getBloodPressureHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeyBpHistory));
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

  static Future<WeightReading?> getLatestWeight() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeyWeight));
    if (raw == null) return null;
    try {
      return WeightReading.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveWeight(WeightReading reading) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey(_kKeyWeight),
      jsonEncode(reading.toJson()),
    );
  }

  static Future<MoodReading?> getLatestMood() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeyMood));
    if (raw == null) return null;
    try {
      return MoodReading.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveMood(MoodReading reading) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeyMood), jsonEncode(reading.toJson()));
  }

  static Future<SymptomLog?> getTodaySymptoms() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeySymptoms));
    if (raw == null) return null;
    try {
      return SymptomLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveSymptoms(SymptomLog log) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey(_kKeySymptoms), jsonEncode(log.toJson()));
  }

  static Future<AppointmentItem?> getNextAppointment() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeyAppointment));
    if (raw == null) return null;
    try {
      return AppointmentItem.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveAppointment(AppointmentItem appointment) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey(_kKeyAppointment),
      jsonEncode(appointment.toJson()),
    );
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
  }

  static Future<List<AppointmentItem>> getAppointments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(_kKeyAppointments));
    if (raw == null) {
      final legacy = await getNextAppointment();
      return legacy == null ? [] : [legacy];
    }
    try {
      final values = (jsonDecode(raw) as List)
          .map((item) => AppointmentItem.fromJson(item as Map<String, dynamic>))
          .toList();
      values.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return values;
    } catch (_) {
      return [];
    }
  }

  static Future<void> deleteAppointment(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final appointments = await getAppointments();
    appointments.removeWhere((item) => item.id == id);
    await prefs.setString(
      _storageKey(_kKeyAppointments),
      jsonEncode(appointments.map((item) => item.toJson()).toList()),
    );
    final upcoming = appointments
        .where((item) => !item.dateTime.isBefore(DateTime.now()))
        .toList();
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
    // Do not show a badge until a notification service stores a real count.
    return 0;
  }
}
