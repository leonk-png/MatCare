import '../models/maternal_health_data.dart';
import '../services/worker_api_client.dart';

abstract interface class DoctorContactsRepository {
  Future<List<DoctorContact>> list();
  Future<DoctorContact> create(DoctorContact contact);
  Future<DoctorContact> update(DoctorContact contact);
  Future<void> setPrimary(String id);
  Future<void> delete(String id);
}

class WorkerDoctorContactsRepository implements DoctorContactsRepository {
  WorkerDoctorContactsRepository(this._client);

  final WorkerApiClient _client;

  @override
  Future<List<DoctorContact>> list() => _client.get<List<DoctorContact>>(
    '/api/doctor-contacts',
    (data) => (data as List<dynamic>)
        .map((row) => DoctorContact.fromJson(row as Map<String, dynamic>))
        .toList(growable: false),
  );

  @override
  Future<DoctorContact> create(DoctorContact contact) =>
      _client.post<DoctorContact>(
        '/api/doctor-contacts',
        contact.toApiJson(),
        (data) => DoctorContact.fromJson(data as Map<String, dynamic>),
      );

  @override
  Future<DoctorContact> update(DoctorContact contact) {
    final id = contact.id;
    if (id == null || id.isEmpty) {
      throw ArgumentError.value(
        id,
        'contact.id',
        'An id is required to update a contact.',
      );
    }
    return _client.put<DoctorContact>(
      '/api/doctor-contacts/$id',
      contact.toApiJson(),
      (data) => DoctorContact.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<void> setPrimary(String id) async {
    await _client.put<Object?>(
      '/api/doctor-contacts/$id/primary',
      const {},
      (data) => data,
    );
  }

  @override
  Future<void> delete(String id) => _client.delete('/api/doctor-contacts/$id');
}
