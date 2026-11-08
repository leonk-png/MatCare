import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/locale_controller.dart';
import '../theme/app_theme.dart';

import 'package:app_settings/app_settings.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../services/matcare_notification_service.dart';
import '../services/worker_api_client.dart';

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
    try {
      final service = MatCareNotificationService.instance;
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
            'MatCare can send gentle pregnancy education and appointment reminders. Messages stay general and will not include private health details.',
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
      backgroundColor: MatCareTheme.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back to profile',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Settings',
                        style: MatCareTheme.headlineWhite(fontSize: 30),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'Personalize your MatCare experience.',
                      style: MatCareTheme.bodyText,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _section(context.l10n.preferencesSection, [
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
                            style: MatCareTheme.tileLabel,
                          ),
                          subtitle: Text(
                            isSw ? 'Kiswahili' : 'English',
                            style: MatCareTheme.captionText,
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: MatCareTheme.tintedSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: MatCareTheme.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isSw ? 'SW' : 'EN',
                                  style: MatCareTheme.captionText.copyWith(
                                    color: MatCareTheme.primaryPink,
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
                    else ...[
                      if (_preferencesError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                          child: Text(
                            _preferencesError!,
                            style: MatCareTheme.captionText,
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
                          style: MatCareTheme.tileLabel,
                        ),
                        subtitle: Text(
                          _permissionLabel,
                          style: MatCareTheme.captionText,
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
                          style: MatCareTheme.tileLabel,
                        ),
                        subtitle: Text(
                          'Sends only to this account’s registered devices.',
                          style: MatCareTheme.captionText,
                        ),
                        onTap: _saving ? null : _sendTestNotification,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                        child: Text(
                          'Preferences are stored in your MatCare account. A signed-in session, API configuration, Firebase setup, and device permission are required for delivery.',
                          style: MatCareTheme.captionText,
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 22),
                  _section('PRIVACY & DATA', [
                    _actionTile(
                      Icons.privacy_tip_outlined,
                      'Health data and privacy',
                      'Your profile is stored locally on this device.',
                      () => _info(
                        'Health data and privacy',
                        'This prototype stores the profile information you enter in device preferences. It does not currently provide cloud sharing, analytics controls, data export, or a connected deletion workflow.',
                      ),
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
        child: Column(children: children),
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
        title: Text(title, style: MatCareTheme.tileLabel),
        subtitle: Text(subtitle, style: MatCareTheme.captionText),
        value: _notificationPreferences[key] == true,
        onChanged: _saving
            ? null
            : (enabled) => _setRemotePreference(key, enabled),
      );

  Widget _staticTile(IconData icon, String title, String subtitle) => ListTile(
    leading: Icon(icon, color: MatCareTheme.primaryPink),
    title: Text(title, style: MatCareTheme.tileLabel),
    subtitle: Text(subtitle, style: MatCareTheme.captionText),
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
        color: destructive ? MatCareTheme.emergency : MatCareTheme.white,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
    subtitle: Text(subtitle, style: MatCareTheme.captionText),
    trailing: Icon(
      Icons.chevron_right_rounded,
      color: MatCareTheme.secondaryText,
    ),
    onTap: onTap,
  );

  void _showLanguageDialog(BuildContext context) {
    final l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MatCareTheme.background,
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
                    style: MatCareTheme.headlineAccent(fontSize: 18),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(
                    Icons.check_circle_rounded,
                    color: MatCareTheme.primaryPink,
                  ),
                  title: Text('English', style: MatCareTheme.bodyText),
                  subtitle: Text(
                    'English (Default)',
                    style: MatCareTheme.captionText,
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
                const Divider(color: MatCareTheme.border, height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.translate_rounded,
                    color: MatCareTheme.primaryPink,
                  ),
                  title: Text('Kiswahili', style: MatCareTheme.bodyText),
                  subtitle: Text(
                    'Kiswahili (Afrika Mashariki)',
                    style: MatCareTheme.captionText,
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
    color: MatCareTheme.inputSurface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: MatCareTheme.border),
  );
}
