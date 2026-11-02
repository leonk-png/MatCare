import 'package:flutter/material.dart';
import '../models/maternal_profile.dart';
import '../services/onboarding_storage.dart';
import '../services/theme_controller.dart';
import '../theme/app_theme.dart';

/// Non-clinical settings backed by the same local profile store used during
/// onboarding. Notification preferences are saved on this device.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  MaternalProfile? _profile;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await OnboardingStorage.loadProfileDraft();
      if (mounted) {
        setState(() {
          _profile = profile;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        _message('We could not load your settings. Please try again.');
      }
    }
  }

  Future<void> _setNotification(
    NotificationPreference preference,
    bool enabled,
  ) async {
    final current = _profile;
    if (current == null || _saving) return;
    final updated = Set<NotificationPreference>.from(
      current.enabledNotifications,
    );
    enabled ? updated.add(preference) : updated.remove(preference);

    setState(() => _saving = true);
    try {
      final next = current.copyWith(
        enabledNotifications: updated,
        notificationProvenance: DataProvenance.provided,
      );
      await OnboardingStorage.saveProfileDraft(next);
      if (mounted) {
        setState(() => _profile = next);
        _message(
          enabled
              ? 'Reminder preference enabled.'
              : 'Reminder preference turned off.',
        );
      }
    } catch (_) {
      if (mounted) {
        _message('We could not save that preference. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final profile = _profile ?? MaternalProfile.initial();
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
                  _section('PREFERENCES', [
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: matCareThemeController,
                      builder: (context, mode, _) => SwitchListTile.adaptive(
                        secondary: Icon(
                          mode == ThemeMode.light
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          color: MatCareTheme.primaryPink,
                        ),
                        title: Text(
                          'Light mode',
                          style: MatCareTheme.tileLabel,
                        ),
                        subtitle: Text(
                          'Use a brighter colour scheme throughout MatCare.',
                          style: MatCareTheme.captionText,
                        ),
                        value: mode == ThemeMode.light,
                        onChanged: (enabled) async {
                          try {
                            await matCareThemeController.setLightMode(enabled);
                          } catch (_) {
                            if (context.mounted) {
                              _message(
                                'We could not save your display preference.',
                              );
                            }
                          }
                        },
                      ),
                    ),
                    _staticTile(
                      Icons.language_rounded,
                      'Language',
                      'English is currently the only language supported in this build.',
                    ),
                    _staticTile(
                      Icons.accessibility_new_rounded,
                      'Accessibility',
                      'MatCare follows your device text size and accessibility settings.',
                    ),
                  ]),
                  const SizedBox(height: 22),
                  _section('NOTIFICATIONS', [
                    _notification(
                      profile,
                      NotificationPreference.appointmentReminders,
                      'Antenatal appointment reminders',
                      'Reminders for appointments you add in MatCare.',
                    ),
                    _notification(
                      profile,
                      NotificationPreference.dailyCheckin,
                      'Pregnancy journey reminders',
                      'Gentle reminders for your pregnancy and postpartum journey.',
                    ),
                    _notification(
                      profile,
                      NotificationPreference.medicationReminders,
                      'Medication reminders',
                      'Only for medication reminders you choose to create.',
                    ),
                    _notification(
                      profile,
                      NotificationPreference.weeklyBabyUpdates,
                      'Health education and wellness',
                      'Pregnancy education and wellbeing updates.',
                    ),
                    _notification(
                      profile,
                      NotificationPreference.communityActivity,
                      'Promotional notifications',
                      'Optional MatCare news and offers.',
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                      child: Text(
                        'This build saves your choices locally. It does not request device notification permission because push notifications are not connected.',
                        style: MatCareTheme.captionText,
                      ),
                    ),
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

  Widget _notification(
    MaternalProfile profile,
    NotificationPreference preference,
    String title,
    String subtitle,
  ) {
    final enabled = profile.enabledNotifications.contains(preference);
    return Semantics(
      label: title,
      value: enabled ? 'Enabled' : 'Disabled',
      child: SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
        secondary: const Icon(
          Icons.notifications_outlined,
          color: MatCareTheme.primaryPink,
        ),
        title: Text(title, style: MatCareTheme.tileLabel),
        subtitle: Text(subtitle, style: MatCareTheme.captionText),
        value: enabled,
        onChanged: _saving
            ? null
            : (value) => _setNotification(preference, value),
      ),
    );
  }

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
      color: destructive ? Colors.redAccent.shade100 : MatCareTheme.primaryPink,
    ),
    title: Text(
      title,
      style: TextStyle(
        color: destructive ? Colors.redAccent.shade100 : MatCareTheme.white,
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

  BoxDecoration _card() => BoxDecoration(
    color: MatCareTheme.inputSurface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: MatCareTheme.border),
  );
}
