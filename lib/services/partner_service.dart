import '../models/partner_models.dart';
import 'clerk_auth_service.dart';
import 'partner_role_controller.dart';
import 'worker_api_client.dart';

/// API boundary for Partner-Mother linking, granular sharing permissions,
/// and read-only Partner Dashboard data.
class PartnerService {
  PartnerService({WorkerApiClient? client})
      : _client = client ??
            WorkerApiClient(accessToken: () => ClerkAuthService().accessToken());

  final WorkerApiClient _client;

  Future<({String role, PartnerLink? activePartnerLink})> fetchRoleAndLink() async {
    final data = await _client.get<Map<String, dynamic>>(
      '/api/partner/role',
      (raw) => raw as Map<String, dynamic>,
    );
    final role = data['role'] as String? ?? 'mother';
    await matCareRoleController.setRole(role);
    final linkJson = data['activePartnerLink'] as Map<String, dynamic>?;
    return (
      role: role,
      activePartnerLink: linkJson != null ? PartnerLink.fromJson(linkJson) : null,
    );
  }

  Future<void> updateRole(String role) async {
    final normalized = role == 'partner' ? 'partner' : 'mother';
    await _client.put<Map<String, dynamic>>(
      '/api/partner/role',
      {'role': normalized},
      (raw) => raw as Map<String, dynamic>,
    );
    await matCareRoleController.setRole(normalized);
  }

  Future<PartnerLink> createInvite({
    String? invitedEmail,
    String? invitedPhone,
    String relationshipLabel = 'Partner',
    PartnerPermissions? permissions,
  }) async {
    final data = await _client.post<Map<String, dynamic>>(
      '/api/partner/invites',
      {
        if (invitedEmail != null && invitedEmail.trim().isNotEmpty)
          'invitedEmail': invitedEmail.trim().toLowerCase(),
        if (invitedPhone != null && invitedPhone.trim().isNotEmpty)
          'invitedPhone': invitedPhone.trim(),
        'relationshipLabel': relationshipLabel.trim().isEmpty
            ? 'Partner'
            : relationshipLabel.trim(),
        if (permissions != null) 'permissions': permissions.toJson(),
      },
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerLink.fromJson(data);
  }

  Future<List<PartnerLink>> listMotherLinks() async {
    final list = await _client.get<List<dynamic>>(
      '/api/partner/links',
      (raw) => raw as List<dynamic>,
    );
    return list
        .map((e) => PartnerLink.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PartnerLink> approveLink(String linkId) async {
    final data = await _client.post<Map<String, dynamic>>(
      '/api/partner/links/$linkId/approve',
      const {},
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerLink.fromJson(data);
  }

  Future<PartnerLink> revokeLink(String linkId) async {
    final data = await _client.post<Map<String, dynamic>>(
      '/api/partner/links/$linkId/revoke',
      const {},
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerLink.fromJson(data);
  }

  Future<PartnerLink> declineLink(String linkId) async {
    final data = await _client.post<Map<String, dynamic>>(
      '/api/partner/links/$linkId/decline',
      const {},
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerLink.fromJson(data);
  }

  Future<PartnerLink> acceptInvite(String linkId) async {
    final data = await _client.post<Map<String, dynamic>>(
      '/api/partner/links/$linkId/accept-invite',
      const {},
      (raw) => raw as Map<String, dynamic>,
    );
    await matCareRoleController.setRole('partner');
    return PartnerLink.fromJson(data);
  }

  Future<PartnerLink> disconnectAccount() async {
    final data = await _client.post<Map<String, dynamic>>(
      '/api/partner/disconnect',
      const {},
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerLink.fromJson(data);
  }

  Future<PartnerProfile> fetchPartnerProfile() async {
    final data = await _client.get<Map<String, dynamic>>(
      '/api/partner/profile',
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerProfile.fromJson(data);
  }

  Future<PartnerProfile> savePartnerProfile({
    String? fullName,
    String? phoneNumber,
    String? country,
    String? relationship,
    String? avatarUrl,
    Map<String, bool>? notificationPreferences,
    Map<String, bool>? privacySettings,
  }) async {
    final data = await _client.put<Map<String, dynamic>>(
      '/api/partner/profile',
      {
        if (fullName != null && fullName.trim().isNotEmpty)
          'fullName': fullName.trim(),
        if (phoneNumber != null)
          'phoneNumber': phoneNumber.trim().isEmpty ? null : phoneNumber.trim(),
        if (country != null)
          'country': country.trim().isEmpty ? null : country.trim(),
        if (relationship != null)
          'relationship': relationship.trim().isEmpty
              ? null
              : relationship.trim(),
        if (avatarUrl != null)
          'avatarUrl': avatarUrl.trim().isEmpty ? null : avatarUrl.trim(),
        'notificationPreferences': ?notificationPreferences,
        'privacySettings': ?privacySettings,
      },
      (raw) => raw as Map<String, dynamic>,
    );
    await matCareRoleController.setRole('partner');
    return PartnerProfile.fromJson(data);
  }

  Future<PartnerLink> updatePermissions(
    String linkId,
    PartnerPermissions permissions,
  ) async {
    final data = await _client.put<Map<String, dynamic>>(
      '/api/partner/links/$linkId/permissions',
      permissions.toJson(),
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerLink.fromJson(data);
  }

  Future<PartnerLink> joinWithCode(String inviteCode) async {
    final data = await _client.post<Map<String, dynamic>>(
      '/api/partner/join',
      {'inviteCode': inviteCode.trim().toUpperCase()},
      (raw) => raw as Map<String, dynamic>,
    );
    await matCareRoleController.setRole('partner');
    return PartnerLink.fromJson(data);
  }

  Future<List<PartnerLink>> listMyPartnerLinks() async {
    final list = await _client.get<List<dynamic>>(
      '/api/partner/my-links',
      (raw) => raw as List<dynamic>,
    );
    return list
        .map((e) => PartnerLink.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PartnerDashboardData> fetchDashboard() async {
    final data = await _client.get<Map<String, dynamic>>(
      '/api/partner/dashboard',
      (raw) => raw as Map<String, dynamic>,
    );
    return PartnerDashboardData.fromJson(data);
  }

  Future<List<PartnerNotificationItem>> fetchNotifications() async {
    final list = await _client.get<List<dynamic>>(
      '/api/partner/notifications',
      (raw) => raw as List<dynamic>,
    );
    return list
        .map((e) => PartnerNotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> markNotificationRead(String id) async {
    await _client.put<Map<String, dynamic>>(
      '/api/partner/notifications/$id/read',
      const {},
      (raw) => raw as Map<String, dynamic>,
    );
  }

  Future<void> markAllNotificationsRead() async {
    await _client.put<Map<String, dynamic>>(
      '/api/partner/notifications/read-all',
      const {},
      (raw) => raw as Map<String, dynamic>,
    );
  }
}
