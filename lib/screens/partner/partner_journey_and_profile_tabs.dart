import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/partner_education_data.dart';
import '../../data/weekly_milestones.dart';
import '../../models/partner_models.dart';
import '../../services/auth_notifier.dart';
import '../../services/locale_controller.dart';
import '../../services/partner_role_controller.dart';
import '../../services/partner_service.dart';
import '../../services/theme_controller.dart';
import '../../services/worker_api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/baby_milestone_card.dart';

/// Dedicated "Partner's Pregnancy Journey" page organized into 7 sections:
/// 1. Pregnancy Overview
/// 2. Weekly Progress
/// 3. Baby Development
/// 4. Pregnancy Milestones
/// 5. Shared Appointments
/// 6. Shared Health Updates
/// 7. Partner Support Tips
///
/// Strictly read-only: partners cannot modify any pregnancy or medical records.
class PartnerJourneyTab extends StatelessWidget {
  const PartnerJourneyTab({
    super.key,
    required this.dashboard,
    this.onNavigateToBaby,
  });

  final PartnerDashboardData dashboard;
  final VoidCallback? onNavigateToBaby;

  @override
  Widget build(BuildContext context) {
    final link = dashboard.link;
    final perms = link?.permissions ?? const PartnerPermissions();
    final overview = dashboard.pregnancyOverview;
    final motherName = link?.motherName ?? 'Your Partner';
    final currentWeek = (overview?.resolvedWeek ?? 1).clamp(1, 40);
    final milestone = milestoneForWeek(currentWeek);
    final appointments = dashboard.appointments ?? [];
    final health = dashboard.health;
    final tips = tipsForWeek(currentWeek);

    final text = MatCareTheme.textColor(context);
    final muted = MatCareTheme.mutedColor(context);

    final dueText = (perms.shareEstimatedDueDate &&
            overview?.estimatedDueDate != null)
        ? DateFormat('MMM d, y').format(overview!.estimatedDueDate!)
        : (perms.shareEstimatedDueDate ? 'Not set' : 'Private');

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        32,
      ),
      children: [
        // Page title + read-only badge
        Row(
          children: [
            Expanded(
              child: Text(
                "Partner's Pregnancy Journey",
                style: TextStyle(
                  color: text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: MatCareTheme.primaryPink.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.visibility_outlined,
                    size: 14,
                    color: MatCareTheme.primaryPink,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Read-only',
                    style: TextStyle(
                      color: MatCareTheme.primaryPink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 1. Pregnancy Overview
        _SectionCard(
          icon: Icons.pregnant_woman_rounded,
          title: '1. Pregnancy Overview',
          child: perms.sharePregnancyOverview
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$motherName • Week $currentWeek of 40 (${overview?.trimester ?? 'Active'})',
                      style: TextStyle(
                        color: text,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Estimated delivery date: $dueText'
                      '${perms.shareEstimatedDueDate && overview?.daysRemaining != null ? ' (${overview!.daysRemaining} days left)' : ''}',
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: overview?.progress ?? (currentWeek / 40),
                        minHeight: 9,
                        backgroundColor:
                            MatCareTheme.primaryPink.withValues(alpha: 0.15),
                        color: MatCareTheme.primaryPink,
                      ),
                    ),
                  ],
                )
              : _PrivateNotice(motherName: motherName, label: 'Pregnancy overview'),
        ),
        const SizedBox(height: 14),

        // 2. Weekly Progress (Visual Timeline from current week through delivery)
        _SectionCard(
          icon: Icons.timeline_rounded,
          title: '2. Weekly Progress (Week $currentWeek → Week 40)',
          child: perms.sharePregnancyOverview
              ? Column(
                  children: [
                    for (final stepWeek in _timelineWeeks(currentWeek))
                      _TimelineStepRow(
                        week: stepWeek,
                        currentWeek: currentWeek,
                        label: stepWeek == 40
                            ? 'Estimated Delivery Window'
                            : 'Week $stepWeek • ${milestoneForWeek(stepWeek).sizeComparison}',
                      ),
                  ],
                )
              : _PrivateNotice(motherName: motherName, label: 'Weekly progress'),
        ),
        const SizedBox(height: 14),

        // 3. Baby Development
        _SectionCard(
          icon: Icons.child_care_rounded,
          title: '3. Baby Development',
          trailing: perms.shareBabyDevelopment && onNavigateToBaby != null
              ? TextButton(
                  onPressed: onNavigateToBaby,
                  child: const Text('Explore Weeks'),
                )
              : null,
          child: perms.shareBabyDevelopment
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BabyMilestoneCard(week: currentWeek),
                    const SizedBox(height: 10),
                    Text(
                      'Size comparison: ${milestone.sizeComparison} (${milestone.lengthCm}, ${milestone.weightG})',
                      style: TextStyle(
                        color: text,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                )
              : _PrivateNotice(motherName: motherName, label: 'Baby development'),
        ),
        const SizedBox(height: 14),

        // 4. Pregnancy Milestones (Completed & Upcoming)
        _SectionCard(
          icon: Icons.flag_rounded,
          title: '4. Pregnancy Milestones',
          child: perms.shareMilestones
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Completed & Current Milestones',
                      style: TextStyle(
                        color: text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final w in _completedMilestoneWeeks(currentWeek))
                      _MilestoneBullet(
                        week: w,
                        text: milestoneForWeek(w).highlights.first,
                        completed: w <= currentWeek,
                      ),
                    const SizedBox(height: 10),
                    Text(
                      'Upcoming Milestones',
                      style: TextStyle(
                        color: text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final w in _upcomingMilestoneWeeks(currentWeek))
                      _MilestoneBullet(
                        week: w,
                        text: milestoneForWeek(w).highlights.first,
                        completed: false,
                      ),
                  ],
                )
              : _PrivateNotice(motherName: motherName, label: 'Pregnancy milestones'),
        ),
        const SizedBox(height: 14),

        // 5. Shared Appointments
        _SectionCard(
          icon: Icons.event_note_rounded,
          title: '5. Shared Appointments',
          child: perms.shareAppointments
              ? (appointments.isEmpty
                  ? Text(
                      'No antenatal appointments shared yet.',
                      style: TextStyle(color: muted, fontSize: 13),
                    )
                  : Column(
                      children: appointments.take(6).map((a) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(
                            a.status == 'completed'
                                ? Icons.check_circle_rounded
                                : Icons.calendar_today_rounded,
                            color: a.status == 'completed'
                                ? MatCareTheme.successColor(context)
                                : MatCareTheme.primaryPink,
                            size: 20,
                          ),
                          title: Text(
                            a.title,
                            style: TextStyle(
                              color: text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${DateFormat('MMM d, y').format(a.appointmentDate)}'
                            '${a.location != null && a.location!.isNotEmpty ? ' • ${a.location}' : ''}',
                            style: TextStyle(color: muted, fontSize: 12.5),
                          ),
                        );
                      }).toList(),
                    ))
              : _PrivateNotice(motherName: motherName, label: 'Shared appointments'),
        ),
        const SizedBox(height: 14),

        // 6. Shared Health Updates
        _SectionCard(
          icon: Icons.monitor_heart_rounded,
          title: '6. Shared Health Updates',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (perms.shareBloodPressure &&
                  (health.bloodPressure?.isNotEmpty ?? false))
                _HealthSummaryRow(
                  label: 'Latest Blood Pressure',
                  value:
                      '${health.bloodPressure!.first.systolic}/${health.bloodPressure!.first.diastolic} mmHg',
                ),
              if (perms.shareWeight && (health.weight?.isNotEmpty ?? false))
                _HealthSummaryRow(
                  label: 'Latest Weight',
                  value:
                      '${health.weight!.first.value.toStringAsFixed(1)} ${health.weight!.first.unit}',
                ),
              if (perms.shareSymptoms && (health.symptoms?.isNotEmpty ?? false))
                _HealthSummaryRow(
                  label: 'Recent Symptoms',
                  value: health.symptoms!.first.symptoms.join(', '),
                ),
              if (perms.shareMood && (health.mood?.isNotEmpty ?? false))
                _HealthSummaryRow(
                  label: 'Recent Mood',
                  value: health.mood!.first.mood,
                ),
              if (perms.shareMedicalInfo &&
                  (health.medicalInfo?.isNotEmpty ?? false)) ...[
                const SizedBox(height: 8),
                Text(
                  'Authorized Medical Records',
                  style: TextStyle(
                    color: text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                ...health.medicalInfo!.take(5).map(
                      (r) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• ${r.title} (${r.recordType})',
                          style: TextStyle(color: muted, fontSize: 12.5),
                        ),
                      ),
                    ),
              ],
              if (!perms.shareBloodPressure &&
                  !perms.shareWeight &&
                  !perms.shareSymptoms &&
                  !perms.shareMood &&
                  !perms.shareHealthUpdates &&
                  !perms.shareMedicalInfo)
                _PrivateNotice(
                  motherName: motherName,
                  label: 'Health & medical updates',
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 7. Partner Support Tips
        _SectionCard(
          icon: Icons.volunteer_activism_rounded,
          title: '7. Partner Support Tips',
          child: Column(
            children: tips
                .map(
                  (tip) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          size: 16,
                          color: MatCareTheme.primaryPink,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tip.title,
                                style: TextStyle(
                                  color: text,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tip.description,
                                style: TextStyle(
                                  color: muted,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  List<int> _timelineWeeks(int currentWeek) {
    final weeks = <int>{currentWeek};
    for (final milestone in const [12, 20, 28, 34, 37, 40]) {
      if (milestone >= currentWeek) weeks.add(milestone);
    }
    final list = weeks.toList()..sort();
    return list;
  }

  List<int> _completedMilestoneWeeks(int currentWeek) {
    final list = [4, 8, 12, 16, 20, 24, 28, 32, 36]
        .where((w) => w <= currentWeek)
        .toList();
    if (list.isEmpty) return [4];
    return list.length > 3 ? list.sublist(list.length - 3) : list;
  }

  List<int> _upcomingMilestoneWeeks(int currentWeek) {
    final list = [8, 12, 16, 20, 24, 28, 32, 36, 40]
        .where((w) => w > currentWeek)
        .take(3)
        .toList();
    return list;
  }
}

/// Dedicated Partner Profile & Settings tab.
class PartnerProfileTab extends StatefulWidget {
  const PartnerProfileTab({
    super.key,
    required this.dashboard,
    required this.partnerName,
    this.partnerEmail,
    this.partnerAvatarUrl,
    required this.service,
    required this.onRefresh,
  });

  final PartnerDashboardData? dashboard;
  final String partnerName;
  final String? partnerEmail;
  final String? partnerAvatarUrl;
  final PartnerService service;
  final Future<void> Function() onRefresh;

  @override
  State<PartnerProfileTab> createState() => _PartnerProfileTabState();
}

class _PartnerProfileTabState extends State<PartnerProfileTab> {
  PartnerProfile? _profile;
  bool _loadingProfile = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!WorkerApiClient.canUseRemoteApi) {
      if (mounted) setState(() => _loadingProfile = false);
      return;
    }
    try {
      final profile = await widget.service.fetchPartnerProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingProfile = false);
    }
  }

  Future<void> _updateNotifPref(String key, bool value) async {
    final current = Map<String, bool>.from(
      _profile?.notificationPreferences ??
          const {
            'pregnancyUpdates': true,
            'appointments': true,
            'milestones': true,
            'permissionChanges': true,
          },
    );
    current[key] = value;
    try {
      final updated = await widget.service.savePartnerProfile(
        notificationPreferences: current,
      );
      if (!mounted) return;
      setState(() => _profile = updated);
    } catch (_) {}
  }

  Future<void> _updatePrivacyPref(String key, bool value) async {
    final current = Map<String, bool>.from(
      _profile?.privacySettings ??
          const {
            'showPhoneToMother': true,
            'showEmailToMother': true,
          },
    );
    current[key] = value;
    try {
      final updated = await widget.service.savePartnerProfile(
        privacySettings: current,
      );
      if (!mounted) return;
      setState(() => _profile = updated);
    } catch (_) {}
  }

  Future<void> _disconnectAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect from partner account?'),
        content: const Text(
          'You will stop receiving pregnancy updates from your partner. Neither account will be deleted, and you can reconnect later with a new invitation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MatCareTheme.emergencyButton,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirm != true || _busy) return;

    setState(() => _busy = true);
    try {
      await widget.service.disconnectAccount();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disconnected from partner account.')),
      );
      await widget.onRefresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: MatCareTheme.emergencyButton,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLight = MatCareTheme.isLight(context);
    final link = widget.dashboard?.link;
    final text = MatCareTheme.textColor(context);
    final muted = MatCareTheme.mutedColor(context);
    final surface = MatCareTheme.surfaceColor(context);
    final border = MatCareTheme.borderColor(context);

    final name = _profile?.fullName.isNotEmpty == true
        ? _profile!.fullName
        : widget.partnerName;
    final email = _profile?.email.isNotEmpty == true
        ? _profile!.email
        : (widget.partnerEmail ?? link?.partnerEmail ?? 'Not set');
    final phone = _profile?.phoneNumber ?? link?.partnerPhone ?? 'Not set';
    final relationship =
        _profile?.relationship ?? link?.relationshipLabel ?? 'Partner';
    final country = _profile?.country ?? 'Not set';
    final avatar = _profile?.avatarUrl ?? widget.partnerAvatarUrl;

    final notifPrefs = _profile?.notificationPreferences ??
        const {
          'pregnancyUpdates': true,
          'appointments': true,
          'milestones': true,
          'permissionChanges': true,
        };
    final privPrefs = _profile?.privacySettings ??
        const {
          'showPhoneToMother': true,
          'showEmailToMother': true,
        };

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        32,
      ),
      children: [
        // Partner Identity Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor:
                    MatCareTheme.primaryPink.withValues(alpha: 0.18),
                backgroundImage: avatar != null && avatar.isNotEmpty
                    ? NetworkImage(avatar)
                    : null,
                child: avatar == null || avatar.isEmpty
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'P',
                        style: const TextStyle(
                          color: MatCareTheme.primaryPink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$relationship • $country',
                      style: TextStyle(
                        color: MatCareTheme.primaryPink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: TextStyle(color: muted, fontSize: 12.5),
                    ),
                    Text(
                      'Phone: $phone',
                      style: TextStyle(color: muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (_loadingProfile)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Connected Pregnant Woman's Account
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Connected Pregnant Woman',
                style: TextStyle(
                  color: text,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (link != null && link.isApproved) ...[
                Text(
                  '${link.motherName ?? 'Your Partner'} (${link.relationshipLabel})',
                  style: TextStyle(color: text, fontWeight: FontWeight.w600),
                ),
                if (link.motherEmail != null)
                  Text(
                    link.motherEmail!,
                    style: TextStyle(color: muted, fontSize: 12.5),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: widget.onRefresh,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Sync Status'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _disconnectAccount,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MatCareTheme.emergencyButton,
                      ),
                      icon: const Icon(Icons.link_off_rounded, size: 18),
                      label: const Text('Disconnect Account'),
                    ),
                  ],
                ),
              ] else ...[
                Text(
                  'No active approved connection.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: widget.onRefresh,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Sync Connection Status'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Notification Preferences
        Material(
          color: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(
                  'Notification Preferences',
                  style: TextStyle(
                    color: text,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              SwitchListTile.adaptive(
                title: const Text('Pregnancy Updates'),
                value: notifPrefs['pregnancyUpdates'] ?? true,
                onChanged: (v) => _updateNotifPref('pregnancyUpdates', v),
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                title: const Text('Shared Appointments'),
                value: notifPrefs['appointments'] ?? true,
                onChanged: (v) => _updateNotifPref('appointments', v),
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                title: const Text('Weekly Milestones'),
                value: notifPrefs['milestones'] ?? true,
                onChanged: (v) => _updateNotifPref('milestones', v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Privacy Settings
        Material(
          color: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(
                  'Privacy Settings',
                  style: TextStyle(
                    color: text,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              SwitchListTile.adaptive(
                title: const Text('Show my phone number to connected partner'),
                value: privPrefs['showPhoneToMother'] ?? true,
                onChanged: (v) => _updatePrivacyPref('showPhoneToMother', v),
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                title: const Text('Show my email to connected partner'),
                value: privPrefs['showEmailToMother'] ?? true,
                onChanged: (v) => _updatePrivacyPref('showEmailToMother', v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // App Settings & Account Actions
        Material(
          color: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              SwitchListTile.adaptive(
                secondary: const Icon(Icons.light_mode_rounded),
                title: const Text('Light Theme'),
                value: isLight,
                onChanged: (v) => matCareThemeController.setThemeMode(
                  v ? ThemeMode.light : ThemeMode.dark,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.language_rounded),
                title: const Text('Language'),
                subtitle: Text(
                  matCareLocaleController.value.languageCode == 'sw'
                      ? 'Kiswahili'
                      : 'English',
                ),
                onTap: () {
                  final next =
                      matCareLocaleController.value.languageCode == 'sw'
                          ? const Locale('en')
                          : const Locale('sw');
                  matCareLocaleController.setLocale(next);
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.lock_reset_rounded),
                title: const Text('Change Password'),
                onTap: () =>
                    Navigator.of(context).pushNamed('/change-password'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.swap_horiz_rounded,
                  color: MatCareTheme.primaryPink,
                ),
                title: const Text('Switch to Maternal Account View'),
                subtitle: const Text('Return to the standard MatCare app'),
                onTap: () async {
                  try {
                    await widget.service.updateRole('mother');
                  } catch (_) {
                    await matCareRoleController.setRole('mother');
                  }
                  if (context.mounted) {
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/home', (_) => false);
                  }
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  Icons.logout_rounded,
                  color: MatCareTheme.errorColor(context),
                ),
                title: Text(
                  'Logout',
                  style: TextStyle(color: MatCareTheme.errorColor(context)),
                ),
                onTap: () async {
                  await AuthNotifier.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/partner-login', (_) => false);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MatCareTheme.surfaceColor(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: MatCareTheme.borderColor(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: MatCareTheme.primaryPink, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _PrivateNotice extends StatelessWidget {
  const _PrivateNotice({required this.motherName, required this.label});

  final String motherName;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 16,
          color: MatCareTheme.mutedColor(context),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label is private. $motherName has not shared this section.',
            style: TextStyle(
              color: MatCareTheme.mutedColor(context),
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.week,
    required this.currentWeek,
    required this.label,
  });

  final int week;
  final int currentWeek;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isCurrent = week == currentWeek;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            isCurrent
                ? Icons.radio_button_checked_rounded
                : Icons.circle_outlined,
            size: 16,
            color: isCurrent
                ? MatCareTheme.primaryPink
                : MatCareTheme.mutedColor(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: isCurrent
                    ? MatCareTheme.primaryPink
                    : MatCareTheme.textColor(context),
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneBullet extends StatelessWidget {
  const _MilestoneBullet({
    required this.week,
    required this.text,
    required this.completed,
  });

  final int week;
  final String text;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            completed
                ? Icons.check_circle_rounded
                : Icons.schedule_rounded,
            size: 16,
            color: completed
                ? MatCareTheme.successColor(context)
                : MatCareTheme.mutedColor(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Week $week: $text',
              style: TextStyle(
                color: MatCareTheme.textColor(context),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthSummaryRow extends StatelessWidget {
  const _HealthSummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: MatCareTheme.mutedColor(context),
                fontSize: 13,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: MatCareTheme.textColor(context),
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
