import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/partner_education_data.dart';
import '../../data/weekly_milestones.dart';
import '../../models/partner_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

// ── 1. Dashboard Overview Tab ────────────────────────────────────────────────

class PartnerDashboardHomeTab extends StatelessWidget {
  const PartnerDashboardHomeTab({
    super.key,
    required this.dashboard,
    required this.partnerName,
    this.partnerAvatarUrl,
    required this.onNavigate,
  });

  final PartnerDashboardData dashboard;
  final String partnerName;
  final String? partnerAvatarUrl;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final overview = dashboard.pregnancyOverview;
    final link = dashboard.link;
    final motherName = link?.motherName ?? 'Your Partner';
    final week = overview?.resolvedWeek ?? 1;
    final milestone = milestoneForWeek(week);
    final progress = overview?.progress ?? 0.0;
    final percent = overview?.progressPercent ?? 0;
    final daysRemaining = overview?.daysRemaining;
    final dueDateText = overview?.estimatedDueDate != null
        ? DateFormat('MMM d, y').format(overview!.estimatedDueDate!)
        : 'Not set';

    final upcomingAppointments =
        (dashboard.appointments ?? []).where((a) => a.isUpcoming).toList();
    final nextAppointment =
        upcomingAppointments.isNotEmpty ? upcomingAppointments.first : null;
    final tips = tipsForWeek(week);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        // Hero Pregnancy Overview Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3E132B), Color(0xFF230A18)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: MatCareTheme.primaryPink.withValues(alpha: 0.4),
            ),
            boxShadow: [
              BoxShadow(
                color: MatCareTheme.primaryPink.withValues(alpha: 0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor:
                        MatCareTheme.primaryPink.withValues(alpha: 0.25),
                    backgroundImage: partnerAvatarUrl != null &&
                            partnerAvatarUrl!.isNotEmpty
                        ? NetworkImage(partnerAvatarUrl!)
                        : null,
                    child: partnerAvatarUrl == null || partnerAvatarUrl!.isEmpty
                        ? Text(
                            partnerName.isNotEmpty
                                ? partnerName[0].toUpperCase()
                                : 'P',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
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
                          'Welcome, $partnerName',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Supporting $motherName (${link?.relationshipLabel ?? 'Partner'})',
                          style: const TextStyle(
                            color: MatCareTheme.blushPink,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Read-only',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (overview == null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'Pregnancy overview is either not yet set or currently private.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                )
              else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            overview.trimester.toUpperCase(),
                            style: const TextStyle(
                              color: MatCareTheme.blushPink,
                              fontSize: 11,
                              letterSpacing: 1.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Week $week of 40',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Estimated Due Date: $dueDateText',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: MatCareTheme.primaryPink.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: MatCareTheme.primaryPink.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            daysRemaining != null
                                ? '${daysRemaining < 0 ? 0 : daysRemaining}'
                                : '—',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'days left',
                            style: TextStyle(
                              color: MatCareTheme.blushPink,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pregnancy Progress',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      MatCareTheme.primaryPink,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (link?.permissions.shareBabyDevelopment ?? true)
                  InkWell(
                    onTap: () => onNavigate(2),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Text(
                            milestone.emoji,
                            style: const TextStyle(fontSize: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Baby is the size of a ${milestone.sizeComparison}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '${milestone.lengthCm} • ${milestone.weightG} — Tap for development details',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white70,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Quick Health Summary (only authorized items)
        _SectionHeader(
          title: 'Shared Health Snapshot',
          actionLabel: 'View all',
          onAction: () => onNavigate(1), // health snapshot
        ),
        const SizedBox(height: 10),
        _QuickHealthGrid(health: dashboard.health),
        const SizedBox(height: 20),

        // Next Appointment
        _SectionHeader(
          title: 'Next Antenatal Visit',
          actionLabel: 'Appointments',
          onAction: () => onNavigate(1), // appointments
        ),
        const SizedBox(height: 10),
        if (!(link?.permissions.shareAppointments ?? false))
          const _PrivacyLockedBanner(
            message: 'Appointments are currently not shared.',
          )
        else if (nextAppointment == null)
          const _EmptyCard(
            icon: Icons.event_available_rounded,
            title: 'No upcoming appointments',
            subtitle: 'New antenatal clinic visits will appear here once scheduled.',
          )
        else
          _AppointmentCard(appointment: nextAppointment),
        const SizedBox(height: 20),

        // Partner Participation Tip
        _SectionHeader(
          title: 'How to Support This Week',
          actionLabel: 'Education',
          onAction: () => onNavigate(1), // education
        ),
        const SizedBox(height: 10),
        if (tips.isNotEmpty)
          _TipCard(tip: tips.first),
      ],
    );
  }
}

class _QuickHealthGrid extends StatelessWidget {
  const _QuickHealthGrid({required this.health});

  final PartnerHealthSnapshot health;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[];
    if (health.bloodPressure != null) {
      final latest = health.bloodPressure!.isNotEmpty
          ? health.bloodPressure!.first
          : null;
      cards.add(
        _MetricCard(
          icon: Icons.monitor_heart_rounded,
          label: 'Blood Pressure',
          value: latest != null
              ? '${latest.systolic}/${latest.diastolic}'
              : 'No readings',
          unit: latest != null ? 'mmHg • ${latest.category}' : '',
          accent: MatCareTheme.primaryPink,
        ),
      );
    }
    if (health.weight != null) {
      final latest = health.weight!.isNotEmpty ? health.weight!.first : null;
      cards.add(
        _MetricCard(
          icon: Icons.monitor_weight_rounded,
          label: 'Weight',
          value: latest != null ? latest.value.toStringAsFixed(1) : 'No logs',
          unit: latest?.unit ?? '',
          accent: const Color(0xFF3B82F6),
        ),
      );
    }
    if (health.bloodSugar != null) {
      final latest =
          health.bloodSugar!.isNotEmpty ? health.bloodSugar!.first : null;
      cards.add(
        _MetricCard(
          icon: Icons.water_drop_rounded,
          label: 'Blood Sugar',
          value: latest != null
              ? latest.valueMgDl.toStringAsFixed(0)
              : 'No readings',
          unit: latest != null ? 'mg/dL (${latest.readingContext})' : '',
          accent: const Color(0xFF10B981),
        ),
      );
    }
    if (health.mood != null) {
      final latest = health.mood!.isNotEmpty ? health.mood!.first : null;
      cards.add(
        _MetricCard(
          icon: Icons.sentiment_satisfied_alt_rounded,
          label: 'Mood',
          value: latest != null ? latest.mood : 'No logs',
          unit: 'Latest check-in',
          accent: const Color(0xFFF59E0B),
        ),
      );
    }

    if (cards.isEmpty) {
      return const _PrivacyLockedBanner(
        message:
            'No health vitals are currently shared. Your partner can enable specific categories in her sharing settings.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = Responsive.columnsForWidth(
          constraints.maxWidth,
          smallMobile: 1,
          mobile: 2,
          largeMobile: 2,
          tablet: 2,
          desktop: 4,
        );
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((c) => SizedBox(width: itemWidth, child: c))
              .toList(),
        );
      },
    );
  }
}

// ── 2. Pregnancy Progress Tab ────────────────────────────────────────────────

class PartnerProgressTab extends StatelessWidget {
  const PartnerProgressTab({super.key, required this.dashboard});

  final PartnerDashboardData dashboard;

  @override
  Widget build(BuildContext context) {
    final overview = dashboard.pregnancyOverview;
    if (overview == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: _PrivacyLockedBanner(
            message:
                'Pregnancy timeline is not shared or not yet configured by your partner.',
          ),
        ),
      );
    }

    final week = overview.resolvedWeek;
    final progress = overview.progress;
    final percent = overview.progressPercent;
    final daysRemaining = overview.daysRemaining;
    final daysElapsed = (progress * 280).round();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 9,
                          backgroundColor: MatCareTheme.borderColor(context),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            MatCareTheme.primaryPink,
                          ),
                        ),
                        Center(
                          child: Text(
                            '$percent%',
                            style: TextStyle(
                              color: MatCareTheme.textColor(context),
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          overview.trimester,
                          style: TextStyle(
                            color: MatCareTheme.accentTextColor(context),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Week $week of 40',
                          style: TextStyle(
                            color: MatCareTheme.textColor(context),
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          daysRemaining != null
                              ? '$daysElapsed days completed • ${daysRemaining < 0 ? 0 : daysRemaining} days to go'
                              : '$daysElapsed days completed',
                          style: TextStyle(
                            color: MatCareTheme.mutedColor(context),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (overview.estimatedDueDate != null) ...[
                const Divider(height: 24),
                Row(
                  children: [
                    const Icon(
                      Icons.event_rounded,
                      color: MatCareTheme.primaryPink,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Estimated Due Date: ${DateFormat('EEEE, MMM d, y').format(overview.estimatedDueDate!)}',
                      style: TextStyle(
                        color: MatCareTheme.textColor(context),
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Trimester Roadmap',
          style: TextStyle(
            color: MatCareTheme.textColor(context),
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        ...kTrimesterGuides.map((guide) {
          final isCurrent = (guide.trimester == 1 && week <= 13) ||
              (guide.trimester == 2 && week >= 14 && week <= 27) ||
              (guide.trimester == 3 && week >= 28);
          final isCompleted = (guide.trimester == 1 && week > 13) ||
              (guide.trimester == 2 && week > 27);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MatCareTheme.surfaceColor(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isCurrent
                    ? MatCareTheme.primaryPink
                    : MatCareTheme.borderColor(context),
                width: isCurrent ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : isCurrent
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                      color: isCompleted
                          ? MatCareTheme.successColor(context)
                          : isCurrent
                              ? MatCareTheme.primaryPink
                              : MatCareTheme.mutedColor(context),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${guide.title} (${guide.weeksRange})',
                        style: TextStyle(
                          color: MatCareTheme.textColor(context),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color:
                              MatCareTheme.primaryPink.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Current',
                          style: TextStyle(
                            color: MatCareTheme.accentTextColor(context),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  guide.summary,
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ── 3. Partner's Health Tab (Strictly Permission-Gated) ──────────────────────

class PartnerHealthTab extends StatelessWidget {
  const PartnerHealthTab({super.key, required this.dashboard});

  final PartnerDashboardData dashboard;

  @override
  Widget build(BuildContext context) {
    final h = dashboard.health;
    final p = dashboard.link?.permissions ?? const PartnerPermissions();
    final motherName = dashboard.link?.motherName ?? 'Your partner';

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        _PrivacyBanner(motherName: motherName),
        const SizedBox(height: 16),

        // Health Alerts & Recommendations
        if (p.shareHealthUpdates) ...[
          _SectionTitle('Health Alerts & Recommendations'),
          const SizedBox(height: 8),
          if (h.alerts == null || h.alerts!.isEmpty)
            const _EmptyCard(
              icon: Icons.verified_rounded,
              title: 'No active health alerts',
              subtitle:
                  'Shared readings are currently within expected ranges.',
            )
          else
            ...h.alerts!.map((a) => _AlertCard(alert: a)),
          const SizedBox(height: 16),
        ],

        // Blood Pressure
        _SectionTitle('Blood Pressure Readings'),
        const SizedBox(height: 8),
        if (!p.shareBloodPressure)
          _PrivateCategoryCard(category: 'Blood pressure', motherName: motherName)
        else if (h.bloodPressure == null || h.bloodPressure!.isEmpty)
          const _EmptyCard(
            icon: Icons.monitor_heart_outlined,
            title: 'No blood pressure readings yet',
            subtitle: 'Readings logged by your partner will appear here.',
          )
        else
          _Card(
            child: Column(
              children: h.bloodPressure!
                  .take(6)
                  .map(
                    (bp) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            MatCareTheme.primaryPink.withValues(alpha: 0.14),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: MatCareTheme.primaryPink,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        '${bp.systolic}/${bp.diastolic} mmHg',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        DateFormat('MMM d, y • h:mm a').format(bp.recordedAt.toLocal()),
                      ),
                      trailing: _StatusBadge(
                        label: bp.category,
                        color: bp.category == 'High'
                            ? MatCareTheme.emergency
                            : bp.category == 'Elevated'
                                ? MatCareTheme.warning
                                : MatCareTheme.successColor(context),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 16),

        // Weight Tracking
        _SectionTitle('Weight Tracking'),
        const SizedBox(height: 8),
        if (!p.shareWeight)
          _PrivateCategoryCard(category: 'Weight tracking', motherName: motherName)
        else if (h.weight == null || h.weight!.isEmpty)
          const _EmptyCard(
            icon: Icons.monitor_weight_outlined,
            title: 'No weight logs yet',
            subtitle: 'Weight entries will appear here once recorded.',
          )
        else
          _Card(
            child: Column(
              children: h.weight!
                  .take(6)
                  .map(
                    (w) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.monitor_weight_rounded,
                        color: Color(0xFF3B82F6),
                      ),
                      title: Text(
                        '${w.value.toStringAsFixed(1)} ${w.unit}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: Text(
                        DateFormat('MMM d, y').format(w.recordedAt.toLocal()),
                        style: TextStyle(
                          color: MatCareTheme.mutedColor(context),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 16),

        // Blood Sugar
        _SectionTitle('Blood Sugar Readings'),
        const SizedBox(height: 8),
        if (!p.shareBloodSugar)
          _PrivateCategoryCard(category: 'Blood sugar', motherName: motherName)
        else if (h.bloodSugar == null || h.bloodSugar!.isEmpty)
          const _EmptyCard(
            icon: Icons.water_drop_outlined,
            title: 'No blood sugar readings yet',
            subtitle: 'Blood sugar readings will appear here when logged.',
          )
        else
          _Card(
            child: Column(
              children: h.bloodSugar!
                  .take(6)
                  .map(
                    (s) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.water_drop_rounded,
                        color: Color(0xFF10B981),
                      ),
                      title: Text(
                        '${s.valueMgDl.toStringAsFixed(0)} mg/dL',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('Context: ${s.readingContext}'),
                      trailing: Text(
                        DateFormat('MMM d').format(s.recordedAt.toLocal()),
                        style: TextStyle(
                          color: MatCareTheme.mutedColor(context),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 16),

        // Recorded Symptoms
        _SectionTitle('Recorded Symptoms'),
        const SizedBox(height: 8),
        if (!p.shareSymptoms)
          _PrivateCategoryCard(category: 'Symptoms', motherName: motherName)
        else if (h.symptoms == null || h.symptoms!.isEmpty)
          const _EmptyCard(
            icon: Icons.healing_rounded,
            title: 'No symptoms recorded',
            subtitle: 'Shared symptom check-ins will appear here.',
          )
        else
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: h.symptoms!
                  .take(5)
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('MMM d, y • h:mm a')
                                .format(entry.recordedAt.toLocal()),
                            style: TextStyle(
                              color: MatCareTheme.mutedColor(context),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: entry.symptoms
                                .map((sym) => Chip(label: Text(sym)))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 16),

        // Recent Clinic Visit Summaries
        _SectionTitle('Recent Clinic Visit Summaries'),
        const SizedBox(height: 8),
        if (!p.shareVisitSummaries)
          _PrivateCategoryCard(
            category: 'Clinic visit summaries',
            motherName: motherName,
          )
        else if (h.visitSummaries == null || h.visitSummaries!.isEmpty)
          const _EmptyCard(
            icon: Icons.assignment_outlined,
            title: 'No completed visit summaries yet',
            subtitle: 'Completed antenatal visit notes will appear here.',
          )
        else
          ...h.visitSummaries!.map((v) => _AppointmentCard(appointment: v)),
      ],
    );
  }
}

// ── 4. Antenatal Appointments Tab ────────────────────────────────────────────

class PartnerAppointmentsTab extends StatelessWidget {
  const PartnerAppointmentsTab({super.key, required this.dashboard});

  final PartnerDashboardData dashboard;

  @override
  Widget build(BuildContext context) {
    final allowed = dashboard.link?.permissions.shareAppointments ?? false;
    final motherName = dashboard.link?.motherName ?? 'Your partner';
    if (!allowed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _PrivateCategoryCard(
            category: 'Antenatal appointments',
            motherName: motherName,
          ),
        ),
      );
    }

    final all = dashboard.appointments ?? [];
    final upcoming = all.where((a) => a.isUpcoming).toList();
    final history = all.where((a) => !a.isUpcoming).toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        12,
        Responsive.pagePadding(context),
        28,
      ),
      children: [
        if (upcoming.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: MatCareTheme.primaryPink.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: MatCareTheme.primaryPink.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_active_rounded,
                  color: MatCareTheme.primaryPink,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Reminder: ${upcoming.first.title} on ${DateFormat('MMM d').format(upcoming.first.appointmentDate)}${upcoming.first.location != null ? ' at ${upcoming.first.location}' : ''}.',
                    style: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _SectionTitle('Upcoming Visits (${upcoming.length})'),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          const _EmptyCard(
            icon: Icons.event_available_rounded,
            title: 'No upcoming visits',
            subtitle: 'Scheduled antenatal appointments will show up here.',
          )
        else
          ...upcoming.map((a) => _AppointmentCard(appointment: a)),
        const SizedBox(height: 20),
        _SectionTitle('Appointment History (${history.length})'),
        const SizedBox(height: 8),
        if (history.isEmpty)
          const _EmptyCard(
            icon: Icons.history_rounded,
            title: 'No past appointments',
            subtitle: 'Completed or past appointments will appear here.',
          )
        else
          ...history.map((a) => _AppointmentCard(appointment: a)),
      ],
    );
  }
}

// ── Shared UI Helpers ────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: MatCareTheme.textColor(context),
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: MatCareTheme.textColor(context),
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: child,
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: MatCareTheme.textColor(context),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (unit.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              unit,
              style: TextStyle(
                color: MatCareTheme.mutedColor(context),
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.appointment});

  final PartnerAppointment appointment;

  @override
  Widget build(BuildContext context) {
    final statusColor = appointment.status == 'completed'
        ? MatCareTheme.successColor(context)
        : appointment.isMissed
            ? MatCareTheme.warning
            : appointment.status == 'cancelled'
                ? MatCareTheme.errorColor(context)
                : MatCareTheme.primaryPink;
    final statusLabel =
        appointment.isMissed ? 'missed' : appointment.status;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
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
              Expanded(
                child: Text(
                  appointment.title,
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              _StatusBadge(
                label: statusLabel.toUpperCase(),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: MatCareTheme.mutedColor(context),
              ),
              const SizedBox(width: 6),
              Text(
                '${DateFormat('EEE, MMM d, y').format(appointment.appointmentDate)}${appointment.appointmentTime != null ? ' • ${appointment.appointmentTime!.substring(0, 5)}' : ''}',
                style: TextStyle(
                  color: MatCareTheme.mutedColor(context),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          if (appointment.location != null &&
              appointment.location!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: MatCareTheme.mutedColor(context),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    appointment.location!,
                    style: TextStyle(
                      color: MatCareTheme.mutedColor(context),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              appointment.notes!,
              style: TextStyle(
                color: MatCareTheme.textColor(context),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PrivacyBanner extends StatelessWidget {
  const _PrivacyBanner({required this.motherName});

  final String motherName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MatCareTheme.secondarySurfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: MatCareTheme.primaryPink,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Read-only view. Only categories authorized by $motherName are visible.',
              style: TextStyle(
                color: MatCareTheme.mutedColor(context),
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyLockedBanner extends StatelessWidget {
  const _PrivacyLockedBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Row(
        children: [
          Icon(
            Icons.visibility_off_outlined,
            color: MatCareTheme.mutedColor(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: MatCareTheme.mutedColor(context),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivateCategoryCard extends StatelessWidget {
  const _PrivateCategoryCard({
    required this.category,
    required this.motherName,
  });

  final String category;
  final String motherName;

  @override
  Widget build(BuildContext context) {
    return _PrivacyLockedBanner(
      message: '$category is private. $motherName has not shared this section.',
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert});

  final PartnerHealthAlert alert;

  @override
  Widget build(BuildContext context) {
    final color = alert.severity == 'high'
        ? MatCareTheme.emergency
        : MatCareTheme.warning;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alert.message,
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final PartnerSupportTip tip;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: MatCareTheme.primaryPink.withValues(alpha: 0.14),
            child: const Icon(
              Icons.volunteer_activism_rounded,
              color: MatCareTheme.primaryPink,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tip.title,
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip.description,
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Row(
        children: [
          Icon(icon, color: MatCareTheme.mutedColor(context), size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
