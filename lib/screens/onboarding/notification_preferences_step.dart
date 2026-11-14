import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 8 of 8 — Notification Preferences.
class NotificationPreferencesStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const NotificationPreferencesStep({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  @override
  State<NotificationPreferencesStep> createState() =>
      _NotificationPreferencesStepState();
}

class _NotificationPreferencesStepState
    extends State<NotificationPreferencesStep> {
  late Set<NotificationPreference> _enabled;

  static const List<NotificationPreference> _allPreferences = [
    NotificationPreference.dailyCheckin,
    NotificationPreference.appointmentReminders,
    NotificationPreference.kickCounter,
    NotificationPreference.medicationReminders,
    NotificationPreference.weeklyBabyUpdates,
    NotificationPreference.communityActivity,
  ];

  @override
  void initState() {
    super.initState();
    _enabled = Set.from(
      widget.profile.enabledNotifications.isNotEmpty
          ? widget.profile.enabledNotifications
          : MaternalProfile.defaultNotifications,
    );
  }

  void _toggle(NotificationPreference pref) {
    setState(() {
      if (_enabled.contains(pref)) {
        _enabled.remove(pref);
      } else {
        _enabled.add(pref);
      }
    });
    final updated = widget.profile.copyWith(
      enabledNotifications: _enabled,
      notificationProvenance: DataProvenance.provided,
    );
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            "Choose which reminders and updates you'd like to receive.",
            style: MatCareTheme.bodySecondary,
          ),
          const SizedBox(height: 24),

          ..._allPreferences.map((pref) {
            final isSelected = _enabled.contains(pref);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: NotificationPreferenceTile(
                label: pref.display,
                selected: isSelected,
                onToggle: () => _toggle(pref),
              ),
            );
          }),

          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                size: 16,
                color: MatCareTheme.accentBlush,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'You can customize or silence alerts anytime in your profile settings.',
                  style: MatCareTheme.captionText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
