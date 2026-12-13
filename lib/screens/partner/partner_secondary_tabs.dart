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
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/baby_milestone_card.dart';

// ── 5. Baby Development Tab ──────────────────────────────────────────────────

class PartnerBabyTab extends StatefulWidget {
  const PartnerBabyTab({super.key, required this.dashboard});

  final PartnerDashboardData dashboard;

  @override
  State<PartnerBabyTab> createState() => _PartnerBabyTabState();
}

class _PartnerBabyTabState extends State<PartnerBabyTab> {
  late int _selectedWeek;

  @override
  void initState() {
    super.initState();
    _selectedWeek =
        (widget.dashboard.pregnancyOverview?.resolvedWeek ?? 20).clamp(4, 40);
  }

  @override
  Widget build(BuildContext context) {
    final allowed = widget.dashboard.link?.permissions.shareBabyDevelopment ?? true;
    if (!allowed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Baby development updates are currently private.',
            style: TextStyle(color: MatCareTheme.mutedColor(context)),
          ),
        ),
      );
    }

    final milestone = milestoneForWeek(_selectedWeek);
    final currentWeek =
        (widget.dashboard.pregnancyOverview?.resolvedWeek ?? 20).clamp(4, 40);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        // Week selector
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: MatCareTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MatCareTheme.borderColor(context)),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _selectedWeek > 4
                    ? () => setState(() => _selectedWeek--)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'Week $_selectedWeek',
                      style: TextStyle(
                        color: MatCareTheme.textColor(context),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _selectedWeek == currentWeek
                          ? 'Current Pregnancy Week'
                          : 'Tap arrows to browse weeks 4–40',
                      style: TextStyle(
                        color: MatCareTheme.mutedColor(context),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _selectedWeek < 40
                    ? () => setState(() => _selectedWeek++)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Reuse MatCare's BabyMilestoneCard
        BabyMilestoneCard(week: _selectedWeek),
        const SizedBox(height: 16),

        // Visual size & growth breakdown
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: MatCareTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MatCareTheme.borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Growth & Milestones at Week $_selectedWeek',
                style: TextStyle(
                  color: MatCareTheme.textColor(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatPill(
                      label: 'Estimated Length',
                      value: milestone.lengthCm,
                      icon: Icons.straighten_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatPill(
                      label: 'Estimated Weight',
                      value: milestone.weightG,
                      icon: Icons.scale_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...milestone.highlights.map(
                (h) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: MatCareTheme.primaryPink,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          h,
                          style: TextStyle(
                            color: MatCareTheme.textColor(context),
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MatCareTheme.secondarySurfaceColor(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: MatCareTheme.primaryPink, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: MatCareTheme.textColor(context),
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: MatCareTheme.mutedColor(context),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 6. Notifications Tab ─────────────────────────────────────────────────────

class PartnerNotificationsTab extends StatelessWidget {
  const PartnerNotificationsTab({
    super.key,
    required this.notifications,
    required this.onMarkRead,
    required this.onMarkAllRead,
  });

  final List<PartnerNotificationItem> notifications;
  final ValueChanged<String> onMarkRead;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    final unread = notifications.where((n) => !n.isRead).length;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Notification Center',
                style: TextStyle(
                  color: MatCareTheme.textColor(context),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (unread > 0)
              TextButton.icon(
                onPressed: onMarkAllRead,
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Mark all read'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (notifications.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MatCareTheme.surfaceColor(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: MatCareTheme.borderColor(context)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  size: 40,
                  color: MatCareTheme.mutedColor(context),
                ),
                const SizedBox(height: 10),
                Text(
                  'All caught up',
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pregnancy updates, clinic visit reminders, and shared health alerts will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          )
        else
          ...notifications.map((n) {
            final (icon, color) = switch (n.category) {
              'health_alert' => (
                  Icons.warning_amber_rounded,
                  MatCareTheme.emergency
                ),
              'appointment' => (
                  Icons.event_rounded,
                  MatCareTheme.primaryPink
                ),
              'missed_appointment' => (
                  Icons.event_busy_rounded,
                  MatCareTheme.warning
                ),
              'shared_data' => (
                  Icons.verified_user_rounded,
                  MatCareTheme.successColor(context)
                ),
              _ => (Icons.auto_awesome_rounded, MatCareTheme.primaryPink),
            };

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: n.isRead
                    ? MatCareTheme.surfaceColor(context)
                    : MatCareTheme.primaryPink.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: n.isRead
                      ? MatCareTheme.borderColor(context)
                      : MatCareTheme.primaryPink.withValues(alpha: 0.35),
                ),
              ),
              child: ListTile(
                onTap: n.isRead ? null : () => onMarkRead(n.id),
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Icon(icon, color: color, size: 20),
                ),
                title: Text(
                  n.title,
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w700,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 2),
                    Text(
                      n.body,
                      style: TextStyle(
                        color: MatCareTheme.mutedColor(context),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('MMM d • h:mm a')
                          .format(n.createdAt.toLocal()),
                      style: TextStyle(
                        color: MatCareTheme.subtleTextColor(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                trailing: n.isRead
                    ? null
                    : Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: MatCareTheme.primaryPink,
                          shape: BoxShape.circle,
                        ),
                      ),
              ),
            );
          }),
      ],
    );
  }
}

// ── 7. Pregnancy Education & Partner Participation Tab ───────────────────────

class PartnerEducationTab extends StatelessWidget {
  const PartnerEducationTab({super.key, required this.currentWeek});

  final int currentWeek;

  @override
  Widget build(BuildContext context) {
    final weeklyTips = tipsForWeek(currentWeek);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        Text(
          'Weekly Partner Tips (Week $currentWeek)',
          style: TextStyle(
            color: MatCareTheme.textColor(context),
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        ...weeklyTips.map(
          (tip) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MatCareTheme.surfaceColor(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: MatCareTheme.borderColor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.volunteer_activism_rounded,
                      color: MatCareTheme.primaryPink,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tip.title,
                        style: TextStyle(
                          color: MatCareTheme.textColor(context),
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        tip.category,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tip.description,
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'Appointment Preparation Tips',
          style: TextStyle(
            color: MatCareTheme.textColor(context),
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MatCareTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MatCareTheme.borderColor(context)),
          ),
          child: Column(
            children: kAppointmentPrepChecklist
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          color: MatCareTheme.successColor(context),
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item,
                            style: TextStyle(
                              color: MatCareTheme.textColor(context),
                              fontSize: 13.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'What to Know Each Trimester',
          style: TextStyle(
            color: MatCareTheme.textColor(context),
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        ...kTrimesterGuides.map(
          (g) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: MatCareTheme.surfaceColor(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: MatCareTheme.borderColor(context)),
            ),
            child: ExpansionTile(
              title: Text(
                '${g.title} (${g.weeksRange})',
                style: TextStyle(
                  color: MatCareTheme.textColor(context),
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              subtitle: Text(
                g.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: MatCareTheme.mutedColor(context),
                  fontSize: 12.5,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'What to expect',
                    style: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ...g.whatToExpect.map(
                  (e) => Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $e',
                        style: TextStyle(
                          color: MatCareTheme.mutedColor(context),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'How you can support',
                    style: TextStyle(
                      color: MatCareTheme.accentTextColor(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ...g.howToSupport.map(
                  (e) => Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $e',
                        style: TextStyle(
                          color: MatCareTheme.textColor(context),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── 8. Partner Settings Tab ──────────────────────────────────────────────────

class PartnerSettingsTab extends StatelessWidget {
  const PartnerSettingsTab({
    super.key,
    required this.dashboard,
    required this.onRefresh,
  });

  final PartnerDashboardData? dashboard;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final isLight = MatCareTheme.isLight(context);
    final link = dashboard?.link;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MatCareTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MatCareTheme.borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Partner Connection',
                style: TextStyle(
                  color: MatCareTheme.textColor(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (link != null && link.isApproved)
                Text(
                  'Connected to ${link.motherName ?? 'your partner'} (${link.relationshipLabel}).',
                  style: TextStyle(color: MatCareTheme.mutedColor(context)),
                )
              else
                Text(
                  'No active approved connection yet.',
                  style: TextStyle(color: MatCareTheme.mutedColor(context)),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Sync Connection Status'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Appearance & Language
        Container(
          decoration: BoxDecoration(
            color: MatCareTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MatCareTheme.borderColor(context)),
          ),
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
                leading: const Icon(
                  Icons.swap_horiz_rounded,
                  color: MatCareTheme.primaryPink,
                ),
                title: const Text('Switch to Maternal Account View'),
                subtitle: const Text('Return to the standard MatCare app'),
                onTap: () async {
                  try {
                    await PartnerService().updateRole('mother');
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
                  'Sign Out',
                  style: TextStyle(color: MatCareTheme.errorColor(context)),
                ),
                onTap: () async {
                  await AuthNotifier.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/login', (_) => false);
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
