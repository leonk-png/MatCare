import 'dart:convert';

import 'clerk_auth_service.dart';
import 'secure_local_preferences.dart';
import 'worker_api_client.dart';

class HealthSummaryShareService {
  HealthSummaryShareService({WorkerApiClient? client})
    : _client =
          client ??
          WorkerApiClient(accessToken: () => ClerkAuthService().accessToken());

  final WorkerApiClient _client;

  Future<String> createShare({
    required bool shareMedical,
    required bool shareEmergencyContact,
  }) async {
    final user = await ClerkAuthService().currentUser();
    if (user == null) {
      throw const WorkerApiException(
        401,
        'AUTHENTICATION_REQUIRED',
        'Sign in to create a secure health summary QR code.',
      );
    }
    final result = await _client.post<Map<String, dynamic>>(
      '/api/health-summary/share',
      {
        'shareMedical': shareMedical,
        'shareEmergencyContact': shareEmergencyContact,
      },
      (data) => data as Map<String, dynamic>,
    );
    final token = result['token'] as String;
    final preferences = await SecureLocalPreferences.getInstance();
    final expiresAt = result['expiresAt'] as String;
    await preferences.setString(
      _storageKey(user.id),
      jsonEncode({
        'token': token,
        'expiresAt': expiresAt,
        'shareMedical': shareMedical,
        'shareEmergencyContact': shareEmergencyContact,
      }),
    );
    final origin = _client.baseUri.origin;
    return '$origin/#/health-summary/$token';
  }

  Future<Map<String, Object?>?> existingShare() async {
    final user = await ClerkAuthService().currentUser();
    if (user == null) return null;
    final preferences = await SecureLocalPreferences.getInstance();
    final raw = await preferences.getString(_storageKey(user.id));
    if (raw == null) return null;
    try {
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      final expiresAt = DateTime.tryParse(saved['expiresAt'] as String? ?? '');
      if (expiresAt == null || !expiresAt.isAfter(DateTime.now())) {
        return null;
      }
      return {
        'url': '${_client.baseUri.origin}/#/health-summary/${saved['token']}',
        'shareMedical': saved['shareMedical'] == true,
        'shareEmergencyContact': saved['shareEmergencyContact'] == true,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> revokeAllShares() async {
    await _client.delete('/api/health-summary/share');
    final user = await ClerkAuthService().currentUser();
    if (user != null) {
      final preferences = await SecureLocalPreferences.getInstance();
      await preferences.remove(_storageKey(user.id));
    }
  }

  Future<Map<String, dynamic>> loadPublicSummary(String token) =>
      _client.postPublic<Map<String, dynamic>>('/api/health-summary/view', {
        'token': token,
      }, (data) => data as Map<String, dynamic>);

  String _storageKey(String userId) =>
      'matcare_health_summary_share_${userId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}';
}
