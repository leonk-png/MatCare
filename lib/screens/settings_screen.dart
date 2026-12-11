import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../l10n/app_localizations.dart';
import '../services/locale_controller.dart';
import '../services/theme_controller.dart';
import '../services/local_data_storage.dart';
import '../services/clerk_auth_service.dart';
import '../services/encrypted_local_backup.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';

import 'package:app_settings/app_settings.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../services/matcare_notification_service.dart';
import '../services/onboarding_storage.dart';
import '../services/worker_api_client.dart';
import '../widgets/cookie_consent_banner.dart';

/// App preferences and account-backed notification controls.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _saving = false;
  bool _preferencesLoading = true;
  String? _preferencesError;
  AuthorizationStatus _permissionStatus = AuthorizationStatus.notDetermined;
  Map<String, dynamic> _notificationPreferences = {
    'pushNotificationsEnabled': false,
    'pregnancyEducationEnabled': false,
    'appointmentRemindersEnabled': false,
    'milestoneNotificationsEnabled': false,
    'generalUpdatesEnabled': false,
  };

  @override
  void initState() {
    super.initState();
    _loadNotificationPreferences();
  }

  Future<void> _loadNotificationPreferences() async {
    final notificationService = MatCareNotificationService.instance;
    if (!ClerkAuthService.isAvailable ||
        !notificationService.isPlatformSupported) {
      if (!mounted) return;
      setState(() {
        _preferencesLoading = false;
        _preferencesError = !ClerkAuthService.isAvailable
            ? 'Account notifications are not available in this build because sign-in is unsupported.'
            : 'Account notifications are not supported in the Flutter Web build.';
      });
      return;
    }
    try {
      final service = notificationService;
      final preferences = await service.loadPreferences();
      final status = await service.permissionStatus();
      if (!mounted) return;
      setState(() {
        _notificationPreferences = preferences;
        _permissionStatus = status;
        _preferencesLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _preferencesLoading = false;
          _preferencesError = 'Could not load account notification preferences. Sign in and check your connection.';
        });
      }
    }
  }

  Future<void> _setRemotePreference(String key, bool enabled) async {
    if (_saving || _preferencesLoading) return;
    if (key == 'pushNotificationsEnabled' && enabled) {
      final explain = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Turn on MatCare notifications?'),
          content: const Text(
            'MatCare can send general pregnancy education and appointment reminders. After you allow notifications, Google Firebase receives an app-installation messaging identifier to deliver them. Messages will not include private health details.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (explain != true) return;
      try {
        final status = await MatCareNotificationService.instance
            .requestPermission();
        if (status != AuthorizationStatus.authorized &&
            status != AuthorizationStatus.provisional) {
          if (mounted) {
            setState(() => _permissionStatus = status);
            _message(
              status == AuthorizationStatus.deniedPermanently
                  ? 'Notifications are blocked. Enable them in device settings.'
                  : 'Notifications are disabled in your device settings.',
            );
          }
          return;
        }
        if (mounted) setState(() => _permissionStatus = status);
      } catch (_) {
        _message(
          'Push notifications are not configured for this app build yet.',
        );
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final next = Map<String, dynamic>.from(_notificationPreferences)
        ..[key] = enabled;
      final saved = await MatCareNotificationService.instance.savePreferences(
        next.map((key, value) => MapEntry(key, value as Object?)),
      );
      var message = enabled
          ? 'Notification preference saved.'
          : 'Notification preference turned off.';
      if (key == 'pushNotificationsEnabled' && !enabled) {
        try {
          await MatCareNotificationService.instance.unregisterCurrentDevice();
        } catch (_) {}
        try {
          await MatCareNotificationService.instance.disableAutoInit();
        } catch (_) {}
      }
      if (enabled && key == 'pushNotificationsEnabled') {
        try {
          await MatCareNotificationService.instance.syncDeviceToken();
        } catch (_) {
          message = 'Preference saved, but this device could not register for push yet.';
        }
      }
      if (mounted) {
        setState(() => _notificationPreferences = saved);
        _message(message);
      }
    } catch (error) {
      if (mounted) {
        _message(
          error is WorkerApiException
              ? error.message
              : 'We could not save that preference. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendTestNotification() async {
    try {
      await MatCareNotificationService.instance.sendTest();
      if (mounted) {
        _message('Test notification sent to your registered devices.');
      }
    } catch (error) {
      if (mounted) {
        _message(
          error is WorkerApiException
              ? error.message
              : 'Could not send a test notification.',
        );
      }
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<String?> _requestBackupPassword({bool confirmPassword = false}) async {
    final password = TextEditingController();
    final confirmation = TextEditingController();
    String? validationError;
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(confirmPassword ? 'Protect your backup' : 'Open backup'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: password,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Backup password',
                  helperText: 'Use at least 12 characters.',
                ),
              ),
              if (confirmPassword) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm backup password',
                  ),
                ),
              ],
              if (validationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  validationError!,
                  style: TextStyle(color: MatCareTheme.emergency),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = password.text;
                if (value.trim().length < 12) {
                  setDialogState(
                    () => validationError = 'Use at least 12 characters.',
                  );
                  return;
                }
                if (confirmPassword && value != confirmation.text) {
                  setDialogState(
                    () => validationError = 'The passwords do not match.',
                  );
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: Text(confirmPassword ? 'Continue' : 'Unlock backup'),
            ),
          ],
        ),
      ),
    );
    password.dispose();
    confirmation.dispose();
    return result;
  }

  Future<void> _exportLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create an encrypted backup?'),
        content: const Text(
          'This backup includes your on-device profile, appointments, health records, emergency contact, diary entries and bump photos. It is encrypted with a password you choose. MatCare cannot recover a forgotten password.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final password = await _requestBackupPassword(confirmPassword: true);
    if (password == null) return;
    if (mounted) setState(() => _saving = true);
    try {
      final json = await LocalDataStorage.exportBackupJson();
      final backup = await EncryptedLocalBackup.encryptJson(
        json,
        password: password,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      final output = await FilePicker.platform.saveFile(
        dialogTitle: 'Save encrypted MatCare backup',
        fileName: 'matcare-backup.matcarebackup',
        type: FileType.custom,
        allowedExtensions: const ['matcarebackup'],
        bytes: backup,
      );
      if (mounted && output != null) {
        _message('Encrypted backup saved. Keep the password somewhere safe.');
      }
    } catch (_) {
      if (mounted) {
        _message('Could not create the encrypted backup. Please try again.');
      }
    } finally {
      if (mounted && _saving) setState(() => _saving = false);
    }
  }

  Future<void> _restoreLocalBackup() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['matcarebackup'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final bytes = file.bytes;
      if (file.size > EncryptedLocalBackup.maxFileBytes || bytes == null) {
        _message('This backup is too large or could not be read.');
        return;
      }

      final password = await _requestBackupPassword();
      if (password == null) return;
      if (mounted) setState(() => _saving = true);
      final data = await EncryptedLocalBackup.decryptJson(
        bytes,
        password: password,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Replace on-device MatCare data?'),
          content: const Text(
            'Restoring replaces the MatCare data currently saved on this device with the backup. It does not change uploaded cloud medical documents or account data.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore backup'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      if (mounted) setState(() => _saving = true);
      await LocalDataStorage.restoreBackupData(data);
      if (!mounted) return;
      await matCareLocaleController.load();
      if (mounted) {
        final completed = await OnboardingStorage.isOnboardingComplete();
        if (!mounted) return;
        setState(() => _saving = false);
        Navigator.of(context).pushNamedAndRemoveUntil(
          completed ? '/home' : '/health-onboarding',
          (_) => false,
        );
      }
    } on FormatException {
      if (mounted) {
        _message('Could not open this backup. Check the password and file.');
      }
    } catch (_) {
      if (mounted) {
        _message(
          'Could not restore the backup. Your existing data is unchanged.',
        );
      }
    } finally {
      if (mounted && _saving) setState(() => _saving = false);
    }
  }

  Future<void> _deleteLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete on-device health data?'),
        content: const Text(
          'This permanently removes MatCare profile, health records, checklists and language preference saved on this device. Uploaded cloud documents are separate; delete them individually in Health > Medical documents.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete local data'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await LocalDataStorage.deleteAll();
    } catch (_) {
      if (mounted) {
        _message('Could not delete all local data. Please try again.');
      }
      return;
    }
    if (mounted) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/onboarding', (_) => false);
    }
  }

  Future<void> _deleteAccount() async {
    if (!ClerkAuthService.isAccountDeletionEnabled) {
      _info(
        'Account deletion is not available',
        'This build has not enabled the complete account deletion service. Your account and its cloud data have not been changed.',
      );
      return;
    }
    if (!WorkerApiClient.canUseRemoteApi) {
      _message(
        'Account deletion is unavailable because the MatCare API is not configured.',
      );
      return;
    }

    final auth = ClerkAuthService();
    try {
      final user = await auth.currentUser();
      if (!mounted) return;
      if (user == null) {
        _message('Sign in before deleting your MatCare account.');
        return;
      }
    } catch (_) {
      if (!mounted) return;
      _message(
        'Could not verify your sign-in. Check your connection and retry.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your MatCare account?'),
        content: const Text(
          'This permanently removes your MatCare cloud profile, health records, uploaded medical documents, and local data, then deletes your sign-in account. This cannot be undone. If you signed in a while ago, sign in again before retrying.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete account and data'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    var cloudDataDeleted = false;
    var localDataDeleted = false;
    try {
      final api = WorkerApiClient(accessToken: auth.accessToken);
      await api.delete('/api/account/data');
      cloudDataDeleted = true;
      await LocalDataStorage.deleteAll();
      localDataDeleted = true;
      await auth.deleteAccount();
      if (mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/onboarding', (_) => false);
      }
    } catch (error) {
      if (!mounted) return;
      final message =
          error is WorkerApiException &&
              error.code == 'SUBSCRIPTION_REVIEW_REQUIRED'
          ? 'Your account has a subscription that needs review before deletion. No account data was removed.'
          : cloudDataDeleted && localDataDeleted
          ? 'MatCare health data was removed, but sign-in account deletion did not finish. Your account remains active; sign in again and retry.'
          : cloudDataDeleted
          ? 'Cloud health data was removed, but local data or account deletion did not finish. Retry account deletion to complete cleanup.'
          : 'Account deletion did not finish. Your sign-in account remains active; some cloud files may already be removed. Retry to continue cleanup.';
      _message(message);
    }
  }

  void _info(String title, String message) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_preferencesLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      body: Container(
        decoration: BoxDecoration(
          color: MatCareTheme.isLight(context)
              ? MatCareTheme.pageColor(context)
              : null,
          gradient: MatCareTheme.isLight(context)
              ? null
              : MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          child: Stack(
            children: [
              ResponsiveContent(
                maxWidth: 760,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    Responsive.pagePadding(context),
                    12,
                    Responsive.pagePadding(context),
                    32,
                  ),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: context.l10n.text(
                            'Back to profile',
                            'Rudi kwenye wasifu',
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            context.l10n.settingsTitle,
                            style: MatCareTheme.headlineWhite(fontSize: 30)
                                .copyWith(
                                  color: MatCareTheme.textColor(context),
                                ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      context.l10n.settingsSubtitle,
                      style: MatCareTheme.bodyText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  _section(context.l10n.preferencesSection, [
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: matCareThemeController,
                      builder: (context, themeMode, _) {
                        final modeLabel = switch (themeMode) {
                          ThemeMode.light => 'Light',
                          ThemeMode.dark => 'Dark',
                          ThemeMode.system => 'System',
                        };
                        return ListTile(
                          leading: Icon(
                            themeMode == ThemeMode.dark
                                ? Icons.dark_mode_rounded
                                : Icons.light_mode_rounded,
                            color: MatCareTheme.primaryPink,
                          ),
                          title: Text(
                            'Appearance',
                            style: MatCareTheme.tileLabel.copyWith(
                              color: MatCareTheme.textColor(context),
                            ),
                          ),
                          subtitle: Text(
                            modeLabel,
                            style: MatCareTheme.captionText.copyWith(
                              color: MatCareTheme.mutedColor(context),
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: MatCareTheme.secondarySurfaceColor(
                                context,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: MatCareTheme.borderColor(context),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  modeLabel,
                                  style: MatCareTheme.captionText.copyWith(
                                    color: MatCareTheme.accentTextColor(context),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.unfold_more_rounded,
                                  size: 16,
                                  color: MatCareTheme.primaryPink,
                                ),
                              ],
                            ),
                          ),
                          onTap: () => _showThemeDialog(context),
                        );
                      },
                    ),
                    ValueListenableBuilder<Locale>(
                      valueListenable: matCareLocaleController,
                      builder: (context, locale, _) {
                        final l10n = context.l10n;
                        final isSw = locale.languageCode == 'sw';
                        return ListTile(
                          leading: const Icon(
                            Icons.language_rounded,
                            color: MatCareTheme.primaryPink,
                          ),
                          title: Text(
                            l10n.languageTitle,
                            style: MatCareTheme.tileLabel.copyWith(
                              color: MatCareTheme.textColor(context),
                            ),
                          ),
                          subtitle: Text(
                            isSw ? 'Kiswahili' : 'English',
                            style: MatCareTheme.captionText.copyWith(
                              color: MatCareTheme.mutedColor(context),
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: MatCareTheme.secondarySurfaceColor(
                                context,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: MatCareTheme.borderColor(context),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isSw ? 'SW' : 'EN',
                                  style: MatCareTheme.captionText
                                      .copyWith(
                                        color: MatCareTheme.mutedColor(context),
                                      )
                                      .copyWith(
                                        color: MatCareTheme.accentTextColor(context),
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.unfold_more_rounded,
                                  size: 16,
                                  color: MatCareTheme.primaryPink,
                                ),
                              ],
                            ),
                          ),
                          onTap: () => _showLanguageDialog(context),
                        );
                      },
                    ),
                    _staticTile(
                      Icons.accessibility_new_rounded,
                      context.l10n.accessibilityTitle,
                      context.l10n.accessibilitySubtitle,
                    ),
                  ]),
                  const SizedBox(height: 22),
                  _section('NOTIFICATIONS', [
                    if (_preferencesLoading)
                      const Padding(
                        padding: EdgeInsets.all(18),
                        child: LinearProgressIndicator(),
                      )
                    else if (!ClerkAuthService.isAvailable)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                        child: Text(
                          _preferencesError!,
                          style: MatCareTheme.captionText.copyWith(
                            color: MatCareTheme.mutedColor(context),
                          ),
                        ),
                      )
                    else ...[
                      if (_preferencesError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                          child: Text(
                            _preferencesError!,
                            style: MatCareTheme.captionText.copyWith(
                              color: MatCareTheme.mutedColor(context),
                            ),
                          ),
                        ),
                      _remoteNotification(
                        'pushNotificationsEnabled',
                        'Push notifications',
                        'Enable MatCare notifications on this device.',
                      ),
                      _remoteNotification(
                        'pregnancyEducationEnabled',
                        'Pregnancy education',
                        'Occasional general learning and wellbeing updates.',
                      ),
                      _remoteNotification(
                        'appointmentRemindersEnabled',
                        'Antenatal appointment reminders',
                        'A general reminder before a scheduled appointment.',
                      ),
                      _remoteNotification(
                        'milestoneNotificationsEnabled',
                        'Pregnancy milestones',
                        'General pregnancy journey milestones.',
                      ),
                      _remoteNotification(
                        'generalUpdatesEnabled',
                        'MatCare updates',
                        'Occasional service updates and a test notification.',
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.verified_user_outlined,
                          color: MatCareTheme.primaryPink,
                        ),
                        title: Text(
                          'Device permission',
                          style: MatCareTheme.tileLabel.copyWith(
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                        subtitle: Text(
                          _permissionLabel,
                          style: MatCareTheme.captionText.copyWith(
                            color: MatCareTheme.mutedColor(context),
                          ),
                        ),
                        trailing: TextButton(
                          onPressed: () => AppSettings.openAppSettings(
                            type: AppSettingsType.notification,
                          ),
                          child: const Text('Settings'),
                        ),
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.notifications_active_outlined,
                          color: MatCareTheme.primaryPink,
                        ),
                        title: Text(
                          'Send test notification',
                          style: MatCareTheme.tileLabel.copyWith(
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                        subtitle: Text(
                          'Sends only to this account’s registered devices.',
                          style: MatCareTheme.captionText.copyWith(
                            color: MatCareTheme.mutedColor(context),
                          ),
                        ),
                        onTap: _saving ? null : _sendTestNotification,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                        child: Text(
                          'Preferences are stored in your MatCare account. A signed-in session, API configuration, Firebase setup, and device permission are required for delivery.',
                          style: MatCareTheme.captionText.copyWith(
                            color: MatCareTheme.mutedColor(context),
                          ),
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 22),
                  _section('OFFLINE ACCESS', [
                    _actionTile(
                      Icons.offline_bolt_outlined,
                      'Saved for offline use',
                      'Appointments, health measurements and your emergency contact stay encrypted on this device.',
                      () => _info(
                        'Available without a connection',
                        'Appointments, health measurements, your profile and emergency contact are saved in encrypted device storage. The app can show these saved details when you are offline. Uploaded cloud medical documents stay in your account; only their last saved list is available offline.',
                      ),
                    ),
                    _actionTile(
                      Icons.sos_rounded,
                      'Open Emergency SOS',
                      'View emergency numbers and your saved trusted contact.',
                      () => Navigator.of(context).pushNamed('/sos'),
                    ),
                  ]),
                  const SizedBox(height: 22),
                  _section('PRIVACY & DATA', [
                    if (ClerkAuthService.isAvailable)
                      _actionTile(
                        Icons.lock_reset_rounded,
                        'Change password',
                        'Set a new password for your MatCare account.',
                        () => Navigator.of(context)
                            .pushNamed('/change-password'),
                      ),
                    _actionTile(
                      Icons.privacy_tip_outlined,
                      'Where your data is stored',
                      'Understand what stays here and what is in your account.',
                      () => _info(
                        'Where your data is stored',
                        'Your profile, pregnancy details, emergency contact, doctor contact, checklists, measurements, symptoms, appointments, medication list, diary entries and bump photos are encrypted in Android Keystore-backed storage or Apple Keychain on this device. Diary entries and bump photos are not uploaded to MatCare. Android backup is disabled, and Apple Keychain items are configured not to migrate to another device. Create an encrypted backup before replacing or erasing your device. The backup password is required to restore it; MatCare cannot recover a forgotten password. Uploaded medical documents are stored separately in private cloud storage linked to your signed-in account and can be deleted individually from Health > Medical documents.\n\nFind Care loads visible map tiles from OpenFreeMap, which receives the viewed map area and your network address. When you search for facilities, MatCare sends a rounded map center to its API, which queries OpenStreetMap data. A route preview sends its start and destination to the public OSRM service. These requests do not include your health profile. Reports about MatCare-curated listings are sent to MatCare and stored for review with the facility name, issue category and description you enter; do not include personal or health information. GPS location is requested only after you choose to use your current location. Live AI requests are sent through MatCare’s API to Google Gemini only after you review and accept the in-app disclosure.',
                      ),
                    ),
                    _actionTile(
                      Icons.download_outlined,
                      'Create encrypted backup',
                      'Protect your local data with a password before saving it.',
                      _exportLocalData,
                    ),
                    _actionTile(
                      Icons.restore_outlined,
                      'Restore encrypted backup',
                      'Restore a backup file saved earlier on this or another device.',
                      _restoreLocalBackup,
                    ),
                    _actionTile(
                      Icons.delete_forever_outlined,
                      'Delete on-device MatCare data',
                      'Remove local profile, health records and language preference.',
                      _deleteLocalData,
                      destructive: true,
                    ),
                    if (ClerkAuthService.isAvailable)
                      _actionTile(
                        Icons.person_remove_outlined,
                        'Delete account and cloud data',
                        ClerkAuthService.isAccountDeletionEnabled &&
                                WorkerApiClient.canUseRemoteApi
                            ? 'Permanently remove your account and uploaded records.'
                            : 'Account deletion is not enabled for this build.',
                        _deleteAccount,
                        destructive: true,
                      ),
                  ]),
                  const SizedBox(height: 22),
                  _section('LEGAL & POLICIES', [
                    _actionTile(
                      Icons.policy_outlined,
                      'Privacy Policy',
                      'Read about our on-device encryption and zero-sale guarantee.',
                      () => Navigator.of(context)
                          .pushNamed('/policies', arguments: {'initialTab': 0}),
                    ),
                    _actionTile(
                      Icons.gavel_outlined,
                      'Terms of Service',
                      'Review acceptable use, medical disclaimer, and emergency guidance.',
                      () => Navigator.of(context)
                          .pushNamed('/policies', arguments: {'initialTab': 1}),
                    ),
                    _actionTile(
                      Icons.cookie_outlined,
                      'Cookie & Tracking Policy',
                      'Understand what cookies and storage keys are utilized.',
                      () => Navigator.of(context)
                          .pushNamed('/policies', arguments: {'initialTab': 2}),
                    ),
                    _actionTile(
                      Icons.tune_rounded,
                      'Cookie & Tracking Preferences',
                      'Manage optional functional cache and diagnostics consent.',
                      () => showCookieConsentModal(context),
                    ),
                  ]),
                  const SizedBox(height: 22),
                  _section('HELP & ABOUT', [
                    _actionTile(
                      Icons.help_outline_rounded,
                      'Help center',
                      'Support content is not configured.',
                      () => _info(
                        'Help center',
                        'A help center has not been configured for this build.',
                      ),
                    ),
                    _actionTile(
                      Icons.bug_report_outlined,
                      'Report a problem',
                      'Support contact is not configured.',
                      () => _info(
                        'Report a problem',
                        'A support contact has not been configured for this build.',
                      ),
                    ),
                    _staticTile(
                      Icons.info_outline_rounded,
                      'About MatCare',
                      'Version 0.1.0',
                    ),
                  ]),
                  const SizedBox(height: 20),
                ],
                ),
              ),
              if (_saving)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0x55000000),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: MatCareTheme.fieldLabel),
      const SizedBox(height: 9),
      Container(
        decoration: _card(),
        child: Material(
          color: MatCareTheme.secondarySurfaceColor(context),
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ),
    ],
  );

  String get _permissionLabel => switch (_permissionStatus) {
    AuthorizationStatus.authorized => 'Allowed',
    AuthorizationStatus.provisional => 'Quiet notifications allowed',
    AuthorizationStatus.denied => 'Blocked; change this in device settings',
    AuthorizationStatus.deniedPermanently =>
      'Blocked; change this in device settings',
    AuthorizationStatus.notDetermined => 'Not requested yet',
  };

  Widget _remoteNotification(String key, String title, String subtitle) =>
      SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
        secondary: const Icon(
          Icons.notifications_outlined,
          color: MatCareTheme.primaryPink,
        ),
        title: Text(
          title,
          style: MatCareTheme.tileLabel.copyWith(
            color: MatCareTheme.textColor(context),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: MatCareTheme.captionText.copyWith(
            color: MatCareTheme.mutedColor(context),
          ),
        ),
        value: _notificationPreferences[key] == true,
        onChanged: _saving
            ? null
            : (enabled) => _setRemotePreference(key, enabled),
      );

  Widget _staticTile(IconData icon, String title, String subtitle) => ListTile(
    leading: Icon(icon, color: MatCareTheme.primaryPink),
    title: Text(
      title,
      style: MatCareTheme.tileLabel.copyWith(
        color: MatCareTheme.textColor(context),
      ),
    ),
    subtitle: Text(
      subtitle,
      style: MatCareTheme.captionText.copyWith(
        color: MatCareTheme.mutedColor(context),
      ),
    ),
  );

  Widget _actionTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool destructive = false,
  }) => ListTile(
    leading: Icon(
      icon,
      color: destructive ? MatCareTheme.emergency : MatCareTheme.primaryPink,
    ),
    title: Text(
      title,
      style: TextStyle(
        color: destructive
            ? MatCareTheme.emergency
            : MatCareTheme.textColor(context),
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
    subtitle: Text(
      subtitle,
      style: MatCareTheme.captionText.copyWith(
        color: MatCareTheme.mutedColor(context),
      ),
    ),
    trailing: Icon(
      Icons.chevron_right_rounded,
      color: MatCareTheme.mutedColor(context),
    ),
    onTap: onTap,
  );

  void _showThemeDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final current = matCareThemeController.value;
        Widget option(
          ThemeMode mode,
          IconData icon,
          String title,
          String subtitle,
        ) {
          final selected = current == mode;
          return ListTile(
            leading: Icon(icon, color: MatCareTheme.primaryPink),
            title: Text(
              title,
              style: MatCareTheme.tileLabel.copyWith(
                color: MatCareTheme.textColor(context),
              ),
            ),
            subtitle: Text(
              subtitle,
              style: MatCareTheme.captionText.copyWith(
                color: MatCareTheme.mutedColor(context),
              ),
            ),
            trailing: selected
                ? const Icon(Icons.done_rounded, color: MatCareTheme.primaryPink)
                : null,
            onTap: () async {
              await matCareThemeController.setThemeMode(mode);
              if (sheetContext.mounted) {
                Navigator.of(sheetContext).pop();
              }
            },
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    'Select appearance',
                    style: MatCareTheme.headlineAccent(fontSize: 18).copyWith(
                      color: MatCareTheme.accentTextColor(context),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                option(
                  ThemeMode.light,
                  Icons.light_mode_rounded,
                  'Light',
                  'Bright, high-contrast daytime theme',
                ),
                option(
                  ThemeMode.dark,
                  Icons.dark_mode_rounded,
                  'Dark',
                  'Deep plum low-light theme',
                ),
                option(
                  ThemeMode.system,
                  Icons.brightness_auto_rounded,
                  'System',
                  'Follow your device appearance setting',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    l10n.selectLanguage,
                    style: MatCareTheme.headlineAccent(fontSize: 18).copyWith(
                      color: MatCareTheme.isLight(context)
                          ? MatCareTheme.primaryDark
                          : MatCareTheme.accentHeadline,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(
                    Icons.check_circle_rounded,
                    color: MatCareTheme.primaryPink,
                  ),
                  title: Text(
                    'English',
                    style: MatCareTheme.bodyText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                  subtitle: Text(
                    'English (Default)',
                    style: MatCareTheme.captionText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                  trailing: matCareLocaleController.value.languageCode == 'en'
                      ? const Icon(
                          Icons.done_rounded,
                          color: MatCareTheme.primaryPink,
                        )
                      : null,
                  onTap: () async {
                    await matCareLocaleController.setLanguageCode('en');
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
                  },
                ),
                Divider(color: MatCareTheme.borderColor(context), height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.translate_rounded,
                    color: MatCareTheme.primaryPink,
                  ),
                  title: Text(
                    'Kiswahili',
                    style: MatCareTheme.bodyText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                  subtitle: Text(
                    'Kiswahili (Afrika Mashariki)',
                    style: MatCareTheme.captionText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                  trailing: matCareLocaleController.value.languageCode == 'sw'
                      ? const Icon(
                          Icons.done_rounded,
                          color: MatCareTheme.primaryPink,
                        )
                      : null,
                  onTap: () async {
                    await matCareLocaleController.setLanguageCode('sw');
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _card() => BoxDecoration(
    color: MatCareTheme.secondarySurfaceColor(context),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: MatCareTheme.borderColor(context)),
  );
}
