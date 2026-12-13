import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_2/models/maternal_profile.dart';
import 'package:flutter_application_2/repositories/matcare_repositories.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';
import 'package:flutter_application_2/services/onboarding_storage.dart';
import 'package:flutter_application_2/services/profile_sync_service.dart';
import 'package:flutter_application_2/services/worker_api_client.dart';

class _MockApiHttpClient extends http.BaseClient {
  _MockApiHttpClient(this._handler);

  final Future<http.Response> Function(http.Request request) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final req = request as http.Request;
    final res = await _handler(req);
    return http.StreamedResponse(
      Stream.value(res.bodyBytes),
      res.statusCode,
      headers: {'content-type': 'application/json', ...res.headers},
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test(
    'WorkerUserProfileRepository.getProfile restores full profile from backend',
    () async {
      final httpClient = _MockApiHttpClient((request) async {
        if (request.url.path == '/api/profile') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'u1',
                'full_name': 'Amina Kimani',
                'onboarding_completed': true,
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/pregnancy') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'preg-1',
                  'pregnancy_status': 'active',
                  'pregnancy_start_date': '2026-01-10',
                  'estimated_due_date': '2026-10-17',
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/health/profile-details') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'blood_type': 'O+',
                'height_cm': 164.5,
                'allergies': ['Penicillin', 'Peanuts'],
                'pre_existing_conditions': ['Anaemia', 'Migraine'],
                'emergency_contact_name': 'Juma Kimani',
                'emergency_contact_phone': '+254700123456',
                'emergency_contact_relation': 'Partner',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/health/weight') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {'id': 'w1', 'value': 62.5, 'unit': 'kg'},
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'success': false, 'error': {'code': 'NOT_FOUND'}}),
          404,
        );
      });

      final client = WorkerApiClient(
        baseUrl: 'https://example.test',
        accessToken: () async => 'test-token',
        httpClient: httpClient,
      );

      final profile = await WorkerUserProfileRepository(client).getProfile();

      expect(profile.userName, 'Amina Kimani');
      expect(profile.onboardingComplete, isTrue);
      expect(profile.lastMenstrualPeriod, DateTime(2026, 1, 10));
      expect(profile.dueDate, DateTime(2026, 10, 17));
      expect(profile.bloodType, BloodType.oPositive);
      expect(profile.heightCm, 164.5);
      expect(profile.allergiesText, 'Penicillin, Peanuts');
      expect(profile.conditions, contains(PreExistingCondition.anaemia));
      expect(profile.otherConditionDetail, 'Migraine');
      expect(profile.emergencyContactName, 'Juma Kimani');
      expect(profile.emergencyContactPhone, '+254700123456');
      expect(profile.emergencyContactRelationship, 'Partner');
      expect(profile.prePregnancyWeightKg, 62.5);

      // Verify persisted locally as well.
      final saved = await OnboardingStorage.loadProfileDraft();
      expect(saved.userName, 'Amina Kimani');
      expect(saved.onboardingComplete, isTrue);
      expect(await OnboardingStorage.isOnboardingComplete(), isTrue);
    },
  );

  test(
    'WorkerUserProfileRepository.saveProfile persists profile, pregnancy, details, and weight',
    () async {
      final requests = <String, Map<String, dynamic>>{};

      final httpClient = _MockApiHttpClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/pregnancy') {
          return http.Response(
            jsonEncode({'success': true, 'data': []}),
            200,
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/health/weight') {
          return http.Response(
            jsonEncode({'success': true, 'data': []}),
            200,
          );
        }
        final body = request.body.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(request.body) as Map<String, dynamic>;
        final requestKey = request.url.path == '/api/profile' &&
                body.containsKey('onboardingCompleted')
            ? '${request.method} ${request.url.path} completion'
            : '${request.method} ${request.url.path}';
        requests[requestKey] = body;
        return http.Response(
          jsonEncode({'success': true, 'data': {}}),
          200,
        );
      });

      final client = WorkerApiClient(
        baseUrl: 'https://example.test',
        accessToken: () async => 'test-token',
        httpClient: httpClient,
      );

      final profile = MaternalProfile(
        userName: 'Neema Hassan',
        dueDate: DateTime(2026, 11, 20),
        lastMenstrualPeriod: DateTime(2026, 2, 13),
        bloodType: BloodType.aNegative,
        heightCm: 160,
        prePregnancyWeightKg: 58,
        allergiesText: 'Latex',
        conditions: {PreExistingCondition.asthma},
        emergencyContactName: 'Ali Hassan',
        emergencyContactPhone: '+255712000111',
        emergencyContactRelationship: 'Spouse',
        onboardingComplete: true,
      );

      await WorkerUserProfileRepository(
        client,
      ).saveProfile(profile, syncWeight: true);

      expect(requests['PUT /api/profile']?['fullName'], 'Neema Hassan');
      expect(
        requests['PUT /api/profile completion']?['onboardingCompleted'],
        isTrue,
      );
      expect(
        requests['PUT /api/health/profile-details']?['bloodType'],
        'A−',
      );
      expect(requests['PUT /api/health/profile-details']?['heightCm'], 160);
      expect(
        requests['PUT /api/health/profile-details']?['allergies'],
        ['Latex'],
      );
      expect(
        requests['PUT /api/health/profile-details']?['preExistingConditions'],
        ['Asthma'],
      );
      expect(
        requests['POST /api/pregnancy']?['estimatedDueDate'],
        '2026-11-20',
      );
      expect(requests['POST /api/health/weight']?['value'], 58);
    },
  );

  test(
    'ProfileSyncService.syncAfterAuth clears previous user draft and saves email',
    () async {
      await OnboardingStorage.setLastUserId('user_old');
      await OnboardingStorage.saveProfileDraft(
        const MaternalProfile(
          userName: 'Old User',
          onboardingComplete: true,
        ),
      );
      await OnboardingStorage.markOnboardingComplete();

      final httpClient = _MockApiHttpClient((request) async {
        if (request.url.path == '/api/profile') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'u2',
                'full_name': 'New User',
                'onboarding_completed': false,
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/pregnancy' ||
            request.url.path == '/api/health/weight') {
          return http.Response(
            jsonEncode({'success': true, 'data': []}),
            200,
          );
        }
        return http.Response(
          jsonEncode({'success': true, 'data': null}),
          200,
        );
      });

      final client = WorkerApiClient(
        baseUrl: 'https://example.test',
        accessToken: () async => 'test-token',
        httpClient: httpClient,
      );

      final synced = await ProfileSyncService.syncAfterAuth(
        const ClerkAuthUser(
          id: 'user_new',
          email: 'new@example.com',
          name: 'New User',
        ),
        client: client,
      );

      expect(synced.userName, 'New User');
      expect(synced.onboardingComplete, isFalse);
      expect(await OnboardingStorage.getLastUserId(), 'user_new');
      expect(await OnboardingStorage.getLastEmail(), 'new@example.com');
    },
  );
}
