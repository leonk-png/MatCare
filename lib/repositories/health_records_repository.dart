import 'dart:typed_data';

import '../models/health_record.dart';
import '../services/worker_api_client.dart';

abstract interface class HealthRecordsRepository {
  Future<List<HealthRecord>> list({String? category});
  Future<HealthRecord> upload({
    required String filePath,
    required String fileName,
    required String title,
    required String category,
  });
  Future<HealthRecord> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String title,
    required String category,
  });
  Future<Uint8List> download(String id);
  Future<void> delete(String id);
}

class WorkerHealthRecordsRepository implements HealthRecordsRepository {
  WorkerHealthRecordsRepository(this._client);
  final WorkerApiClient _client;

  @override
  Future<List<HealthRecord>> list({String? category}) async {
    final query = <String, String>{'page': '1', 'pageSize': '50'};
    final normalizedCategory = category?.trim();
    if (normalizedCategory != null && normalizedCategory.isNotEmpty) {
      query['category'] = normalizedCategory;
    }
    final rows = await _client.get<Map<String, dynamic>>(
      '/api/health-records?${Uri(queryParameters: query).query}',
      _asJsonObject,
    );
    final items = rows['items'];
    if (items is! List) {
      throw const FormatException(
        'Health records response is missing its items list.',
      );
    }
    return items
        .map((item) => HealthRecord.fromJson(_asJsonObject(item)))
        .toList(growable: false);
  }

  @override
  Future<HealthRecord> upload({
    required String filePath,
    required String fileName,
    required String title,
    required String category,
  }) async {
    final record = await _client.uploadFile(
      path: '/api/health-records/upload',
      filePath: filePath,
      fileName: fileName,
      title: title,
      category: category,
    );
    return HealthRecord.fromJson(record);
  }

  @override
  Future<HealthRecord> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String title,
    required String category,
  }) async {
    final record = await _client.uploadBytes(
      path: '/api/health-records/upload',
      bytes: bytes,
      fileName: fileName,
      title: title,
      category: category,
    );
    return HealthRecord.fromJson(record);
  }

  @override
  Future<Uint8List> download(String id) => _client.downloadFile(
    '/api/health-records/${Uri.encodeComponent(id)}/download',
  );

  @override
  Future<void> delete(String id) =>
      _client.delete('/api/health-records/${Uri.encodeComponent(id)}');
}

Map<String, dynamic> _asJsonObject(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('Health records API returned an invalid object.');
}
