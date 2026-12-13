import 'package:flutter/foundation.dart';

import '../models/maternal_profile.dart';
import '../repositories/matcare_repositories.dart';
import 'clerk_auth_service.dart';
import 'onboarding_storage.dart';
import 'worker_api_client.dart';

/// Coordinates local and remote maternal profile persistence across sign-in,
/// onboarding, and app startup so returning users do not need to re-enter
/// their details.
class ProfileSyncService {
  ProfileSyncService._();

  /// Restores the user's saved profile from the backend after authentication
  /// (and pushes an existing local profile if the backend has none yet).
  ///
  /// If a different account signs in on the same device, the previous user's
  /// local draft is cleared before restoring the new user's data.
  static Future<MaternalProfile> syncAfterAuth(
    ClerkAuthUser user, {
    WorkerApiClient? client,
  }) async {
    final lastUserId = await OnboardingStorage.getLastUserId();
    if (lastUserId != null && lastUserId != user.id) {
      await OnboardingStorage.resetOnboarding();
    }
    await OnboardingStorage.setLastUserId(user.id);
    if (user.email.trim().isNotEmpty) {
      await OnboardingStorage.setLastEmail(user.email.trim());
    }

    var localProfile = await OnboardingStorage.loadProfileDraft();
    final canUseRemote = client != null || WorkerApiClient.canUseRemoteApi;

    if (canUseRemote) {
      final api =
          client ??
          WorkerApiClient(accessToken: () => ClerkAuthService().accessToken());
      final repo = WorkerUserProfileRepository(api);
      try {
        var synced = await repo.getProfile();
        localProfile = synced;
      } catch (e) {
        debugPrint('Remote profile sync after auth failed: $e');
        throw ProfileAccountSyncException(e);
      }
    }

    if ((localProfile.userName == null ||
            localProfile.userName!.trim().isEmpty) &&
        user.name != null &&
        user.name!.trim().isNotEmpty) {
      localProfile = localProfile.copyWith(userName: user.name!.trim());
      await OnboardingStorage.saveProfileDraft(localProfile);
    }

    return localProfile;
  }

  /// Saves the completed onboarding profile locally and syncs it to the
  /// backend when available. Remote errors are rethrown after the local save
  /// so the caller can tell the user that account sync needs a retry.
  static Future<void> saveCompletedOnboarding(
    MaternalProfile profile, {
    WorkerApiClient? client,
  }) async {
    final completed = profile.copyWith(onboardingComplete: true);

    final canUseRemote = client != null || WorkerApiClient.canUseRemoteApi;
    if (!canUseRemote) {
      await OnboardingStorage.saveProfileDraft(completed);
      await OnboardingStorage.markOnboardingComplete();
      return;
    }

    if (ClerkAuthService.isAvailable) {
      final user = await ClerkAuthService().currentUser();
      if (user != null) {
        await OnboardingStorage.setLastUserId(user.id);
        if (user.email.trim().isNotEmpty) {
          await OnboardingStorage.setLastEmail(user.email.trim());
        }
      }
    }

    final api =
        client ??
        WorkerApiClient(accessToken: () => ClerkAuthService().accessToken());
    // Keep local data available offline, but don't report onboarding as fully
    // saved when the configured account sync failed. The caller can show the
    // error and let the user retry instead of silently losing cloud sync.
    try {
      await WorkerUserProfileRepository(api)
          .saveProfile(completed, syncWeight: true);
      await OnboardingStorage.saveProfileDraft(completed);
      await OnboardingStorage.markOnboardingComplete();
    } catch (error) {
      throw ProfileAccountSyncException(error);
    }
  }
}

/// Indicates that local onboarding was saved but its account sync failed.
class ProfileAccountSyncException implements Exception {
  const ProfileAccountSyncException(this.cause);

  final Object cause;

  @override
  String toString() => cause.toString();
}
