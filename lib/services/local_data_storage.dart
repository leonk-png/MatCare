import 'dart:convert';

import 'secure_local_preferences.dart';

/// Export and deletion helpers for all MatCare-owned on-device preferences.
class LocalDataStorage {
  LocalDataStorage._();

  static Future<String> exportJson() async {
    final data = await (await SecureLocalPreferences.getInstance())
        .exportData();
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  static Future<String> exportBackupJson() async {
    final data = await (await SecureLocalPreferences.getInstance())
        .exportBackupData();
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  static Future<void> restoreBackupData(Map<String, dynamic> data) =>
      SecureLocalPreferences.getInstance().then(
        (storage) => storage.restoreBackupData(data),
      );

  /// Removes profile, tracker, emergency-contact, checklist, sync-queue, and
  /// MatCare preference values while preserving unrelated app preferences.
  static Future<void> deleteAll() async {
    await (await SecureLocalPreferences.getInstance()).deleteAll();
  }
}
