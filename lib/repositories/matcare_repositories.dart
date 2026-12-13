import '../models/maternal_health_data.dart';
import '../models/maternal_profile.dart';
import '../services/onboarding_storage.dart';
import '../services/worker_api_client.dart';

/// Phase 2 API boundary. Phase 3 implementations will call Cloudflare Workers;
/// neither implementation may connect Flutter directly to Neon.
abstract class UserProfileRepository {
  Future<MaternalProfile> getProfile();
  Future<void> saveProfile(MaternalProfile profile);
}

abstract class PregnancyProfileRepository {
  Future<PregnancyProfileSummary?> getActivePregnancy();
}

abstract class AppointmentRepository {
  Future<List<AppointmentItem>> listAppointments();
  Future<void> save(AppointmentItem appointment);
  Future<void> cancel(String appointmentId);
}

abstract class PregnancyEducationRepository {
  Future<List<PregnancyEducationItem>> forWeek(int week);
}

class PregnancyProfileSummary {
  const PregnancyProfileSummary({
    required this.id,
    required this.status,
    this.startDate,
    this.dueDate,
  });

  final String id;
  final String status;
  final DateTime? startDate;
  final DateTime? dueDate;
}

class PregnancyEducationItem {
  const PregnancyEducationItem({
    required this.id,
    required this.week,
    required this.title,
    required this.content,
    required this.category,
  });

  final String id;
  final int week;
  final String title;
  final String content;
  final String category;
}

/// Safe local implementation used until the Worker API is available.
class LocalAppointmentRepository implements AppointmentRepository {
  @override
  Future<List<AppointmentItem>> listAppointments() =>
      MaternalHealthStorage.getAppointments();

  @override
  Future<void> save(AppointmentItem appointment) =>
      MaternalHealthStorage.saveAppointment(appointment);

  @override
  Future<void> cancel(String appointmentId) =>
      MaternalHealthStorage.deleteAppointment(appointmentId);
}

/// Local-first adapter retained from Phase 1 until a Worker-backed repository
/// is introduced. It has no network or database credentials.
class LocalUserProfileRepository implements UserProfileRepository {
  @override
  Future<MaternalProfile> getProfile() => OnboardingStorage.loadProfileDraft();

  @override
  Future<void> saveProfile(MaternalProfile profile) =>
      OnboardingStorage.saveProfileDraft(profile);
}

/// Cloudflare Worker implementation. Supply a OIDC JWT template that includes
/// an email claim; local implementations remain the default until the app opts in.
class WorkerUserProfileRepository implements UserProfileRepository {
  WorkerUserProfileRepository(this._client);
  final WorkerApiClient _client;

  @override
  Future<MaternalProfile> getProfile() async {
    var profile = await OnboardingStorage.loadProfileDraft();

    final userRow = await _client.get<Map<String, dynamic>?>(
      '/api/profile',
      (data) => data as Map<String, dynamic>?,
    );
    final remoteName = _trimmedOrNull(userRow?['full_name'] as String?);
    final remoteOnboardingComplete = userRow?['onboarding_completed'] == true;
    if (remoteName != null) {
      profile = profile.copyWith(userName: remoteName);
    }

    try {
      final active = await WorkerPregnancyProfileRepository(_client)
          .getActivePregnancy();
      if (active != null &&
          (active.startDate != null || active.dueDate != null)) {
        final startDate = _dateOnlyOrNull(active.startDate);
        final dueDate = _dateOnlyOrNull(active.dueDate);
        profile = profile.copyWith(
          lastMenstrualPeriod: startDate,
          dueDate: dueDate,
          pregnancyDateMethod: startDate != null
              ? PregnancyDateMethod.lmp
              : PregnancyDateMethod.dueDate,
          pregnancyTimelineProvenance: DataProvenance.provided,
        );
      }
    } catch (_) {
      rethrow;
    }

    try {
      final details = await _client.get<Map<String, dynamic>?>(
        '/api/health/profile-details',
        (data) => data as Map<String, dynamic>?,
      );
      if (details != null) {
        final parsedBloodType = _parseBloodType(
          details['blood_type'] as String?,
        );
        final heightVal = (details['height_cm'] as num?)?.toDouble();
        final allergiesList = _stringList(details['allergies']);
        final conditionsList = _stringList(details['pre_existing_conditions']);
        final ecName = _trimmedOrNull(
          details['emergency_contact_name'] as String?,
        );
        final ecPhone = _trimmedOrNull(
          details['emergency_contact_phone'] as String?,
        );
        final ecRelation = _trimmedOrNull(
          details['emergency_contact_relation'] as String?,
        );

        final parsedConditions = <PreExistingCondition>{};
        final extraConditions = <String>[];
        for (final raw in conditionsList) {
          final match = _parseCondition(raw);
          if (match != null) {
            parsedConditions.add(match);
          } else {
            extraConditions.add(raw);
          }
        }

        final hasHealthDetails =
            (parsedBloodType != null && parsedBloodType != BloodType.unknown) ||
            (heightVal != null && heightVal > 0) ||
            allergiesList.isNotEmpty ||
            conditionsList.isNotEmpty ||
            ecName != null ||
            ecPhone != null;

        if (hasHealthDetails) {}

        profile = profile.copyWith(
          bloodType: parsedBloodType ?? profile.bloodType,
          bloodTypeProvenance:
              parsedBloodType != null && parsedBloodType != BloodType.unknown
              ? DataProvenance.provided
              : profile.bloodTypeProvenance,
          heightCm: (heightVal != null && heightVal > 0)
              ? heightVal
              : profile.heightCm,
          heightProvenance: (heightVal != null && heightVal > 0)
              ? DataProvenance.provided
              : profile.heightProvenance,
          allergiesText: allergiesList.isNotEmpty
              ? allergiesList.join(', ')
              : profile.allergiesText,
          allergiesProvenance: allergiesList.isNotEmpty
              ? DataProvenance.provided
              : profile.allergiesProvenance,
          conditions: parsedConditions.isNotEmpty
              ? parsedConditions
              : profile.conditions,
          otherConditionDetail: extraConditions.isNotEmpty
              ? extraConditions.join(', ')
              : profile.otherConditionDetail,
          conditionsProvenance: conditionsList.isNotEmpty
              ? DataProvenance.provided
              : profile.conditionsProvenance,
          emergencyContactName: ecName ?? profile.emergencyContactName,
          emergencyContactPhone: ecPhone ?? profile.emergencyContactPhone,
          emergencyContactRelationship:
              ecRelation ?? profile.emergencyContactRelationship,
          emergencyContactProvenance:
              (ecName != null || ecPhone != null || ecRelation != null)
              ? DataProvenance.provided
              : profile.emergencyContactProvenance,
        );
      }
    } catch (_) {
      rethrow;
    }

    if (profile.prePregnancyWeightKg == null) {
      try {
        final weights = await _client.get<List<dynamic>>(
          '/api/health/weight',
          (data) => data as List<dynamic>,
        );
        if (weights.isNotEmpty) {
          final latest = weights.first;
          if (latest is Map<String, dynamic>) {
            final rawVal = (latest['value'] as num?)?.toDouble();
            final unit = latest['unit'] as String?;
            if (rawVal != null && rawVal > 0) {
              final weightKg = unit == 'lb' ? rawVal * 0.45359237 : rawVal;
              profile = profile.copyWith(
                prePregnancyWeightKg: weightKg,
                weightProvenance: DataProvenance.provided,
              );
            }
          }
        }
      } catch (_) {
        rethrow;
      }
    }

    profile = profile.copyWith(onboardingComplete: remoteOnboardingComplete);

    await OnboardingStorage.saveProfileDraft(profile);
    if (profile.onboardingComplete) {
      await OnboardingStorage.markOnboardingComplete();
    }
    return profile;
  }

  @override
  Future<void> saveProfile(
    MaternalProfile profile, {
    bool syncWeight = false,
  }) async {
    await OnboardingStorage.saveProfileDraft(profile);

    final trimmedName = _trimmedOrNull(profile.userName, max: 120);
    await _client.put('/api/profile', {
      'fullName': trimmedName,
    }, (data) => data);

    final allergies = profile.allergiesText
        ?.split(RegExp(r'[,\n]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => s.length > 100 ? s.substring(0, 100) : s)
        .take(50)
        .toList();

    final conditions = <String>[
      ...profile.conditions.map((c) => c.display),
      if (_trimmedOrNull(profile.otherConditionDetail, max: 100) != null)
        _trimmedOrNull(profile.otherConditionDetail, max: 100)!,
    ].take(50).toList();

    final healthPayload = <String, Object?>{
      if (profile.bloodType != null) 'bloodType': profile.bloodType!.display,
      if (profile.heightCm != null &&
          profile.heightCm! > 0 &&
          profile.heightCm! <= 300)
        'heightCm': profile.heightCm,
      'allergies': ?allergies,
      if (conditions.isNotEmpty) 'preExistingConditions': conditions,
      if (_trimmedOrNull(profile.emergencyContactName, max: 120) != null)
        'emergencyContactName': _trimmedOrNull(
          profile.emergencyContactName,
          max: 120,
        ),
      if (_trimmedOrNull(profile.emergencyContactPhone, max: 40) != null)
        'emergencyContactPhone': _trimmedOrNull(
          profile.emergencyContactPhone,
          max: 40,
        ),
      if (_trimmedOrNull(profile.emergencyContactRelationship, max: 60) != null)
        'emergencyContactRelation': _trimmedOrNull(
          profile.emergencyContactRelationship,
          max: 60,
        ),
    };

    if (healthPayload.isNotEmpty) {
      await _client.put(
        '/api/health/profile-details',
        healthPayload,
        (data) => data,
      );
    }

    var startDate = profile.lastMenstrualPeriod;
    var dueDate = profile.dueDate;
    if (startDate == null &&
        dueDate == null &&
        profile.pregnancyWeekNumber != null &&
        profile.pregnancyWeekNumber! >= 1 &&
        profile.pregnancyWeekNumber! <= 45) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      startDate = today.subtract(
        Duration(days: (profile.pregnancyWeekNumber! - 1) * 7),
      );
      dueDate = startDate.add(const Duration(days: 280));
    }

    if (startDate != null || dueDate != null) {
      final startStr = startDate != null ? _isoDate(startDate) : null;
      final dueStr = dueDate != null ? _isoDate(dueDate) : null;
      final datesValid =
          startDate == null ||
          dueDate == null ||
          !_dateOnly(dueDate).isBefore(_dateOnly(startDate));
      if (datesValid) {
        final active = await WorkerPregnancyProfileRepository(_client)
            .getActivePregnancy();
        if (active != null) {
          await _client.put('/api/pregnancy/${active.id}', {
            'pregnancyStartDate': ?startStr,
            'estimatedDueDate': ?dueStr,
          }, (data) => data);
        } else {
          await _client.post('/api/pregnancy', {
            'pregnancyStartDate': ?startStr,
            'estimatedDueDate': ?dueStr,
            'pregnancyStatus': 'active',
          }, (data) => data);
        }
      }
    }

    if (syncWeight &&
        profile.prePregnancyWeightKg != null &&
        profile.prePregnancyWeightKg! > 0 &&
        profile.prePregnancyWeightKg! <= 500) {
      final existingWeights = await _client.get<List<dynamic>>(
        '/api/health/weight',
        (data) => data as List<dynamic>,
      );
      if (existingWeights.isEmpty) {
        await _client.post('/api/health/weight', {
          'value': profile.prePregnancyWeightKg,
          'unit': 'kg',
        }, (data) => data);
      }
    }

    if (profile.onboardingComplete) {
      await _client.put('/api/profile', {
        'onboardingCompleted': true,
      }, (data) => data);
    }
  }
}

class WorkerPregnancyProfileRepository implements PregnancyProfileRepository {
  WorkerPregnancyProfileRepository(this._client);
  final WorkerApiClient _client;

  @override
  Future<PregnancyProfileSummary?> getActivePregnancy() async {
    final items = await _client.get<List<dynamic>>(
      '/api/pregnancy',
      (data) => data as List<dynamic>,
    );
    final active = items
        .cast<Map<String, dynamic>?>()
        .whereType<Map<String, dynamic>>()
        .firstWhere(
          (item) => item['pregnancy_status'] == 'active',
          orElse: () => <String, dynamic>{},
        );
    if (active.isEmpty) return null;
    return PregnancyProfileSummary(
      id: active['id'] as String,
      status: active['pregnancy_status'] as String,
      startDate: _parseDate(active['pregnancy_start_date']),
      dueDate: _parseDate(active['estimated_due_date']),
    );
  }
}

class WorkerAppointmentRepository implements AppointmentRepository {
  WorkerAppointmentRepository(this._client);
  final WorkerApiClient _client;

  @override
  Future<List<AppointmentItem>> listAppointments() async {
    final rows = await _client.get<List<dynamic>>(
      '/api/appointments',
      (data) => data as List<dynamic>,
    );
    return rows.cast<Map<String, dynamic>>().map(_appointmentFromApi).toList();
  }

  /// Creates and returns the server-assigned appointment ID for callers that
  /// need to edit or cancel the item later.
  Future<AppointmentItem> create(AppointmentItem appointment) async {
    final row = await _client.post<Map<String, dynamic>>(
      '/api/appointments',
      _appointmentToApi(appointment),
      (data) => data as Map<String, dynamic>,
    );
    return _appointmentFromApi(row);
  }

  @override
  Future<void> save(AppointmentItem appointment) async {
    if (RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(appointment.id)) {
      await _client.put(
        '/api/appointments/${appointment.id}',
        _appointmentToApi(appointment),
        (data) => data,
      );
    } else {
      await create(appointment);
    }
  }

  @override
  Future<void> cancel(String appointmentId) =>
      _client.delete('/api/appointments/$appointmentId');
}

class WorkerPregnancyEducationRepository
    implements PregnancyEducationRepository {
  WorkerPregnancyEducationRepository(this._client);
  final WorkerApiClient _client;

  @override
  Future<List<PregnancyEducationItem>> forWeek(int week) async {
    if (week < 1 || week > 45) return const [];
    final rows = await _client.get<List<dynamic>>(
      '/api/education/$week',
      (data) => data as List<dynamic>,
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map(
          (row) => PregnancyEducationItem(
            id: row['id'] as String,
            week: row['pregnancy_week'] as int,
            title: row['title'] as String,
            content: row['content'] as String,
            category: row['category'] as String,
          ),
        )
        .toList();
  }
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

String? _trimmedOrNull(String? value, {int? max}) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  if (max != null && trimmed.length > max) return trimmed.substring(0, max);
  return trimmed;
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime? _dateOnlyOrNull(DateTime? d) => d == null ? null : _dateOnly(d);

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

List<String> _stringList(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<String>()
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
}

BloodType? _parseBloodType(String? raw) {
  final value = raw?.trim();
  if (value == null || value.isEmpty) return null;
  final normalized = value.replaceAll('-', '−');
  for (final type in BloodType.values) {
    if (type.display.toLowerCase() == normalized.toLowerCase()) {
      return type;
    }
  }
  return null;
}

PreExistingCondition? _parseCondition(String raw) {
  final normalized = raw.trim().toLowerCase();
  for (final condition in PreExistingCondition.values) {
    if (condition.display.toLowerCase() == normalized) {
      return condition;
    }
  }
  return null;
}

Map<String, Object?> _appointmentToApi(AppointmentItem value) => {
  'title': value.title,
  'appointmentType': value.provider.isEmpty ? 'antenatal' : value.provider,
  'appointmentDate': value.dateTime.toIso8601String().substring(0, 10),
  'appointmentTime': null,
  'location': value.facility,
  'notes': value.notes,
};

AppointmentItem _appointmentFromApi(Map<String, dynamic> row) {
  final date = DateTime.parse(row['appointment_date'] as String);
  final time = row['appointment_time'] as String?;
  final timeParts = time?.split(':') ?? const ['0', '0'];
  return AppointmentItem(
    id: row['id'] as String,
    title: row['title'] as String,
    provider: row['appointment_type'] as String? ?? 'antenatal',
    facility: row['location'] as String? ?? '',
    dateTime: DateTime(
      date.year,
      date.month,
      date.day,
      int.tryParse(timeParts[0]) ?? 0,
      int.tryParse(timeParts[1]) ?? 0,
    ),
    notes: row['notes'] as String?,
  );
}

class LocalPregnancyProfileRepository implements PregnancyProfileRepository {
  @override
  Future<PregnancyProfileSummary?> getActivePregnancy() async {
    final profile = await OnboardingStorage.loadProfileDraft();
    final startDate = profile.lastMenstrualPeriod;
    final dueDate = profile.dueDate;
    if (startDate == null && dueDate == null) return null;
    return PregnancyProfileSummary(
      id: 'local-active-pregnancy',
      status: 'active',
      startDate: startDate,
      dueDate: dueDate,
    );
  }
}

/// Development content only. The Worker implementation will retrieve reviewed
/// entries from pregnancy_education and enforce no client-side database access.
class DevelopmentPregnancyEducationRepository
    implements PregnancyEducationRepository {
  const DevelopmentPregnancyEducationRepository();

  @override
  Future<List<PregnancyEducationItem>> forWeek(int week) async => [
    PregnancyEducationItem(
      id: 'development-week-$week-growth',
      week: week,
      title: 'Week $week: baby growth',
      content: 'Educational content will be provided by the MatCare API.',
      category: 'baby_growth',
    ),
  ];
}
