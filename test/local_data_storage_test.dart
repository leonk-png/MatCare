import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/services/local_data_storage.dart';
import 'package:flutter_application_2/services/secure_local_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'matcare_profile_draft': '{"allergiesText":"peanuts"}',
      'matcare_health_bp_history': '[]',
      'matcare_legacy_notes': '{malformed json',
      'matcare_language_code': 'sw',
      'companion_token': 'encoded health snapshot',
      'unrelated_preference': 'keep',
    });
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('exports all MatCare preferences as readable JSON', () async {
    final json = await LocalDataStorage.exportJson();
    final export = jsonDecode(json) as Map<String, dynamic>;

    expect(json, contains('matcare_profile_draft'));
    expect(json, contains('peanuts'));
    expect(json, contains('matcare_health_bp_history'));
    expect(json, contains('companion_token'));
    expect(export['_exportMetadata']['schemaVersion'], 1);
    expect(export['matcare_profile_draft'], {'allergiesText': 'peanuts'});
    expect(export['matcare_health_bp_history'], isEmpty);
    expect(export['matcare_language_code'], 'sw');
    expect(export['companion_token'], 'encoded health snapshot');
    expect(export['matcare_legacy_notes'], '{malformed json');

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('matcare_profile_draft'), isNull);
    expect(
      await const FlutterSecureStorage().read(
        key: 'matcare_local_v1_matcare_profile_draft',
      ),
      isNotNull,
    );
  });

  test(
    'cleans up a plaintext copy left by an interrupted secure migration',
    () async {
      SharedPreferences.setMockInitialValues({
        'matcare_profile_draft': 'plaintext copy',
      });
      FlutterSecureStorage.setMockInitialValues({
        'matcare_local_v1_matcare_profile_draft': '"secure value"',
      });

      final preferences = await SecureLocalPreferences.getInstance();
      expect(
        await preferences.getString('matcare_profile_draft'),
        'secure value',
      );

      final sharedPreferences = await SharedPreferences.getInstance();
      expect(sharedPreferences.getString('matcare_profile_draft'), isNull);
      expect(
        await const FlutterSecureStorage().read(
          key: 'matcare_local_v1_matcare_profile_draft',
        ),
        '"secure value"',
      );
    },
  );

  test(
    'deletes every MatCare preference but preserves unrelated values',
    () async {
      await LocalDataStorage.deleteAll();
      final prefs = await SharedPreferences.getInstance();

      expect(
        prefs.getKeys().where(
          (key) =>
              (key.startsWith('matcare_') && key != 'matcare_language_code') ||
              key == 'companion_token',
        ),
        isEmpty,
      );
      expect(prefs.getString('matcare_language_code'), isNull);
      expect(prefs.getString('unrelated_preference'), 'keep');
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    },
  );

  test(
    'deletion waits for a queued write and leaves no MatCare data',
    () async {
      final preferences = await SecureLocalPreferences.getInstance();
      final pendingWrite = preferences.setString(
        'matcare_health_weight_history',
        '[{"weight":64}]',
      );
      final deletion = LocalDataStorage.deleteAll();

      await Future.wait([pendingWrite, deletion]);

      final sharedPreferences = await SharedPreferences.getInstance();
      expect(
        sharedPreferences.getString('matcare_health_weight_history'),
        isNull,
      );
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    },
  );
}
