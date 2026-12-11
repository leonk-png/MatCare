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
        if (localProfile.onboardingComplete && !synced.onboardingComplete) {
          final merged = _fillMissingFromLocal(synced, localProfile);
          try {
            await repo.saveProfile(merged, syncWeight: true);
          } catch (e) {
            debugPrint('Profile push to remote failed: $e');
          }
          synced = merged.copyWith(onboardingComplete: true);
          await OnboardingStorage.saveProfileDraft(synced);
          await OnboardingStorage.markOnboardingComplete();
        }
        localProfile = synced;
      } catch (e) {
        debugPrint('Remote profile sync after auth failed: $e');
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
    await OnboardingStorage.saveProfileDraft(completed);
    await OnboardingStorage.markOnboardingComplete();

    final canUseRemote = client != null || WorkerApiClient.canUseRemoteApi;
    if (!canUseRemote) return;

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
    await WorkerUserProfileRepository(api).saveProfile(
      completed,
      syncWeight: true,
    );
  }

  static MaternalProfile _fillMissingFromLocal(
    MaternalProfile remote,
    MaternalProfile local,
  ) {
    return remote.copyWith(
      userName: (remote.userName?.trim().isNotEmpty ?? false)
          ? remote.userName
          : local.userName,
      pregnancyDateMethod:
          remote.pregnancyDateMethod ?? local.pregnancyDateMethod,
      dueDate: remote.dueDate ?? local.dueDate,
      lastMenstrualPeriod:
          remote.lastMenstrualPeriod ?? local.lastMenstrualPeriod,
      pregnancyWeekNumber:
          remote.pregnancyWeekNumber ?? local.pregnancyWeekNumber,
      pregnancyTimelineProvenance:
          remote.pregnancyTimelineProvenance != DataProvenance.skipped
          ? remote.pregnancyTimelineProvenance
          : local.pregnancyTimelineProvenance,
      conditions: remote.conditions.isNotEmpty
          ? remote.conditions
          : local.conditions,
      otherConditionDetail:
          (remote.otherConditionDetail?.trim().isNotEmpty ?? false)
          ? remote.otherConditionDetail
          : local.otherConditionDetail,
      conditionsProvenance:
          remote.conditionsProvenance != DataProvenance.skipped
          ? remote.conditionsProvenance
          : local.conditionsProvenance,
      allergiesText: remote.allergiesText ?? local.allergiesText,
      allergiesProvenance:
          remote.allergiesProvenance != DataProvenance.skipped
          ? remote.allergiesProvenance
          : local.allergiesProvenance,
      heightCm: remote.heightCm ?? local.heightCm,
      preferHeightInFeet: remote.preferHeightInFeet || local.preferHeightInFeet,
      heightProvenance: remote.heightProvenance != DataProvenance.skipped
          ? remote.heightProvenance
          : local.heightProvenance,
      prePregnancyWeightKg:
          remote.prePregnancyWeightKg ?? local.prePregnancyWeightKg,
      preferWeightInLbs: remote.preferWeightInLbs || local.preferWeightInLbs,
      weightProvenance: remote.weightProvenance != DataProvenance.skipped
          ? remote.weightProvenance
          : local.weightProvenance,
      bloodType: remote.bloodType ?? local.bloodType,
      bloodTypeProvenance:
          remote.bloodTypeProvenance != DataProvenance.skipped
          ? remote.bloodTypeProvenance
          : local.bloodTypeProvenance,
      emergencyContactName:
          remote.emergencyContactName ?? local.emergencyContactName,
      emergencyContactPhone:
          remote.emergencyContactPhone ?? local.emergencyContactPhone,
      emergencyContactRelationship:
          remote.emergencyContactRelationship ??
          local.emergencyContactRelationship,
      emergencyContactProvenance:
          remote.emergencyContactProvenance != DataProvenance.skipped
          ? remote.emergencyContactProvenance
          : local.emergencyContactProvenance,
      enabledNotifications: local.enabledNotifications,
      notificationProvenance: local.notificationProvenance,
      onboardingComplete: true,
    );
  }
}
