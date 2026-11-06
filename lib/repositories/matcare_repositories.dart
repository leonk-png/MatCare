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
    final current = await OnboardingStorage.loadProfileDraft();
    final result = await _client.get<Map<String, dynamic>?>(
      '/api/profile',
      (data) => data as Map<String, dynamic>?,
    );
    final name = result?['full_name'] as String?;
    return name == null ? current : current.copyWith(userName: name);
  }

  @override
  Future<void> saveProfile(MaternalProfile profile) async {
    await _client.put('/api/profile', {
      'fullName': profile.userName,
    }, (data) => data);
    await OnboardingStorage.saveProfileDraft(profile);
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

Map<String, Object?> _appointmentToApi(AppointmentItem value) => {
  'title': value.title,
  'appointmentType': value.provider.isEmpty ? 'antenatal' : value.provider,
  'appointmentDate': value.dateTime.toIso8601String().substring(0, 10),
  'appointmentTime':
      '${value.dateTime.hour.toString().padLeft(2, '0')}:${value.dateTime.minute.toString().padLeft(2, '0')}:00',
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
