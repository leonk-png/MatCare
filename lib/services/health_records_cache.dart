import 'dart:convert';

import '../models/health_record.dart';
import 'secure_local_preferences.dart';

/// Encrypted on-device snapshot of cloud health-document metadata.
/// The private document files themselves stay in cloud storage.
class HealthRecordsCache {
  HealthRecordsCache._();

  static const _key = 'matcare_health_records_metadata_cache';

  static Future<List<HealthRecord>> read() async {
    final storage = await SecureLocalPreferences.getInstance();
    final raw = await storage.getString(_key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((item) => HealthRecord.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static Future<void> write(List<HealthRecord> records) async {
    final storage = await SecureLocalPreferences.getInstance();
    await storage.setString(
      _key,
      jsonEncode(records.map((record) => record.toJson()).toList()),
    );
  }
}
