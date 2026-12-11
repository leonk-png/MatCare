import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../models/maternal_profile.dart';
import '../models/maternal_health_data.dart';
import '../services/onboarding_storage.dart';
import '../services/clerk_auth_service.dart';
import '../utils/pregnancy_timeline.dart';
import '../widgets/home_action_sheets.dart';
import '../widgets/home_skeleton.dart';
import 'profile_screen.dart';
import 'calorie_scanner_screen.dart';

/// The official MatCare Home Dashboard for expectant and new mothers.
class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const HomeScreen({super.key, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool get _lightMode => Theme.of(context).brightness == Brightness.light;
  Color get _pageBackground =>
      _lightMode ? MatCareTheme.lightBackground : MatCareTheme.background;
  Color get _surface =>
      _lightMode ? MatCareTheme.lightSurface : MatCareTheme.cardSurface;
  Color get _secondarySurface => _lightMode
      ? MatCareTheme.lightSecondarySurface
      : MatCareTheme.tintedSurface;
  Color get _outline =>
      _lightMode ? MatCareTheme.lightBorder : MatCareTheme.border;
  Color get _text => MatCareTheme.textColor(context);
  Color get _muted => MatCareTheme.mutedColor(context);
  Color get _accentText =>
      _lightMode ? const Color(0xFFC90055) : MatCareTheme.accentHeadline;
  MaternalProfile? _profile;
  ClerkAuthUser? _clerkUser;
  BloodPressureReading? _latestBp;
  WeightReading? _latestWeight;
  MoodReading? _latestMood;
  SymptomLog? _todaySymptoms;
  AppointmentItem? _nextAppointment;
  int _unreadNotifications = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllDashboardData();
  }

  Future<void> _loadAllDashboardData() async {
    final profile = await OnboardingStorage.loadProfileDraft();
    ClerkAuthUser? clerkUser;
    if (ClerkAuthService.isAvailable) {
      try {
        clerkUser = await ClerkAuthService().currentUser();
      } catch (_) {}
    }
    final bp = await MaternalHealthStorage.getLatestBloodPressure();
    final weight = await MaternalHealthStorage.getLatestWeight();
    final mood = await MaternalHealthStorage.getLatestMood();
    final symptoms = await MaternalHealthStorage.getTodaySymptoms();
    final appointment = await MaternalHealthStorage.getNextAppointment();
    final unread = await MaternalHealthStorage.getUnreadNotificationCount();

    if (mounted) {
      setState(() {
        _profile = profile;
        _clerkUser = clerkUser;
        _latestBp = bp;
        _latestWeight = weight;
        _latestMood = mood;
        _todaySymptoms = symptoms;
        _nextAppointment = appointment;
        _unreadNotifications = unread;
        _isLoading = false;
      });
    }
  }

  Future<void> _navigateToTab(int index) async {
    if (index == 5) {
      // Profile is a separate route pushed on top of the scaffold.
      // Pass onNavigateTab so Profile can switch back to a tab (e.g. Journey).
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProfileScreen(onNavigateTab: widget.onNavigateTab),
        ),
      );
      if (mounted) {
        _loadAllDashboardData();
      }
      return;
    }
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    }
    // If onNavigateTab is null this screen is not inside MainNavigationScaffold;
    // no fallback push is needed as tab-switching is not available.
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning,';
    } else if (hour < 17) {
      return 'Good afternoon,';
    } else {
      return 'Good evening,';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const HomeDashboardSkeleton();
    }

    final userName = _profile?.userName?.trim();
    final hPad = Responsive.pagePadding(context);

    return Scaffold(
      backgroundColor: _pageBackground,
      body: Container(
        decoration: BoxDecoration(
          color: _lightMode ? _pageBackground : null,
          gradient: _lightMode ? null : MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: MatCareTheme.primaryPink,
            backgroundColor: _surface,
            onRefresh: _loadAllDashboardData,
            child: ResponsiveContent(
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // ── 1. Compact Personalized Header ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 8),
                      child: _buildHeader(),
                    ),
                  ),

                  // ── 2. Warm Personalized Greeting ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 20),
                      child: _buildGreeting(userName),
                    ),
                  ),

                  // ── 3. Primary Feature: Pregnancy Journey Card ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      child: _buildPregnancyJourneyCard(),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 28)),

                  // ── 4. Daily Maternal Health Summary (2x2 Grid) ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      child: _buildHealthSummarySection(),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 28)),

                  // ── 5. Quick Actions (Care Toolkit) ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      child: _buildCareToolkitSection(),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 28)),

                  // ── 6. Upcoming Antenatal Appointments ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      child: _buildAppointmentsSection(),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 28)),
                  // 7. AI pregnancy assistant
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      child: _buildAiAssistantSection(),
                    ),
                  ),

                  // Bottom padding ensuring content doesn't hit the bottom bar
                  const SliverToBoxAdapter(child: SizedBox(height: 36)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ──────────────────────────── Header ──────────────────────────────

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          button: true,
          label: 'Profile',
          child: GestureDetector(
            onTap: () => _navigateToTab(5), // Profile Tab
            child: Stack(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _surface,
                    border: Border.all(
                      color: MatCareTheme.primaryPink.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    image:
                        _clerkUser?.imageUrl != null &&
                            _clerkUser!.imageUrl!.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(_clerkUser!.imageUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child:
                      (_clerkUser?.imageUrl != null &&
                          _clerkUser!.imageUrl!.isNotEmpty)
                      ? null
                      : Icon(
                          Icons.person_rounded,
                          color: _accentText,
                          size: 24,
                        ),
                ),
                Positioned(
                  bottom: 1,
                  right: 1,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: MatCareTheme.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: _pageBackground, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Right: Emergency SOS & Notification Bell
        Row(
          children: [
            // Emergency SOS Button
            Semantics(
              button: true,
              label: 'Emergency help',
              child: InkWell(
                onTap: () => Navigator.of(context).pushNamed('/sos'),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: MatCareTheme.emergency.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: MatCareTheme.emergency.withValues(alpha: 0.6),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_rounded,
                        color: MatCareTheme.emergency,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'SOS',
                        style: TextStyle(
                          color: MatCareTheme.emergency,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Notification Bell with badge
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => HomeActionSheets.showNotificationsSheet(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: _outline),
                    ),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      color: _muted,
                      size: 20,
                    ),
                  ),
                  if (_unreadNotifications > 0)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: MatCareTheme.primaryPink,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          _unreadNotifications.toString(),
                          style: TextStyle(
                            color: MatCareTheme.onAccentColor(context),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ──────────────────────────── Greeting ──────────────────────────────

  Widget _buildGreeting(String? name) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getTimeGreeting(),
          style: MatCareTheme.headlineWhite(fontSize: 26)
              .copyWith(color: _text),
        ),
        Text(
          name?.isNotEmpty == true ? name! : 'Welcome to MatCare',
          style: MatCareTheme.headlineAccent(fontSize: 28)
              .copyWith(color: _accentText),
        ),
        const SizedBox(height: 6),
        Text(
          'Your wellbeing matters. Let\'s check in on you and your little one.',
          style: MatCareTheme.bodySecondary.copyWith(color: _muted),
        ),
      ],
    );
  }

  // ──────────────────────────── Pregnancy Journey Card ──────────────────────────────

  Widget _buildPregnancyJourneyCard() {
    final timeline = _profile == null ? null : pregnancyTimelineFor(_profile!);

    // Check if pregnancy timeline information is present
    if (timeline == null) {
      // Empty state per requirements
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.favorite_border_rounded,
                  color: MatCareTheme.primaryPink,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text('YOUR PREGNANCY', style: MatCareTheme.fieldLabel),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Track your pregnancy',
              style: MatCareTheme.headlineWhite(fontSize: 20)
                  .copyWith(color: _text),
            ),
            const SizedBox(height: 6),
            Text(
              'Add your due date to follow weekly milestones, kick counts, and appointment schedules.',
              style: MatCareTheme.bodySecondary.copyWith(color: _muted),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () async {
                await Navigator.of(context).pushNamed('/health-onboarding');
                if (mounted) {
                  _loadAllDashboardData();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: MatCareTheme.primaryPink,
                foregroundColor: MatCareTheme.onAccentColor(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Set up pregnancy'),
            ),
          ],
        ),
      );
    }

    final currentWeek = timeline.week;
    final currentDay = timeline.day;
    final trimester = timeline.trimester;
    final progress = timeline.progress;
    final dateFormat = DateFormat('d MMMM yyyy');

    return GestureDetector(
      onTap: () => _navigateToTab(1), // Open full Journey screen
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: MatCareTheme.primaryPink.withValues(alpha: 0.35),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Tag & Trimester badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('YOUR PREGNANCY', style: MatCareTheme.fieldLabel),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: MatCareTheme.primaryPink.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    trimester.toUpperCase(),
                    style: TextStyle(
                      color: _accentText,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Week & Day Heading with forward arrow
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Week $currentWeek · Day $currentDay',
                    style: MatCareTheme.headlineWhite(fontSize: 24)
                        .copyWith(color: _text),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _pageBackground.withValues(alpha: 0.6),
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: _accentText,
                    size: 18,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),
            Text(
              'Your little one is growing every day.',
              style: MatCareTheme.bodySecondary.copyWith(color: _muted),
            ),

            const SizedBox(height: 18),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: _lightMode
                    ? MatCareTheme.lightBorder
                    : MatCareTheme.progressTrack,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MatCareTheme.primaryPink,
                ),
              ),
            ),

            const SizedBox(height: 14),

            if (timeline.dueDate != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: _muted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Estimated due date:',
                            overflow: TextOverflow.ellipsis,
                            style: MatCareTheme.captionText.copyWith(
                              color: _muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    dateFormat.format(timeline.dueDate!),
                    style: TextStyle(
                      color: _text,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            if (timeline.dueDate != null) ...[
              const SizedBox(height: 4),
              Text(
                '${timeline.remainingDays()} days to go',
                style: MatCareTheme.captionText.copyWith(color: _muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ──────────────────────────── Health Summary ──────────────────────────────

  Widget _buildHealthSummarySection() {
    final dateFormat = DateFormat('d MMM, h:mm a');
    final completedCount = [
      _latestBp != null,
      _latestWeight != null,
      _latestMood != null,
      _todaySymptoms != null,
    ].where((c) => c).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your health today',
                    style: MatCareTheme.headlineWhite(fontSize: 20)
                        .copyWith(color: _text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Small check-ins help you stay connected to your wellbeing.',
                    style: MatCareTheme.bodySecondary.copyWith(color: _muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: completedCount > 0
                    ? MatCareTheme.primaryPink.withValues(alpha: 0.16)
                    : _secondarySurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: completedCount > 0
                      ? MatCareTheme.primaryPink.withValues(alpha: 0.35)
                      : _outline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    completedCount == 4
                        ? Icons.check_circle_rounded
                        : Icons.pie_chart_outline_rounded,
                    size: 13,
                    color: completedCount > 0 ? MatCareTheme.blushPink : _muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$completedCount of 4',
                    style: TextStyle(
                      color: completedCount > 0
                          ? MatCareTheme.blushPink
                          : _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Responsive Metric Grid (1 col on <340px, 2x2 on mobile, 4-across on tablet/desktop)
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = Responsive.columnsForWidth(
              constraints.maxWidth,
              smallMobile: 1,
              mobile: 2,
              largeMobile: 2,
              tablet: 4,
              desktop: 4,
            );
            const gap = 12.0;
            final cardWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
            final cards = [
              _buildMetricCard(
                icon: Icons.monitor_heart_rounded,
                iconColor: MatCareTheme.primaryPink,
                title: 'Blood pressure',
                value: _latestBp?.display ?? 'Not recorded',
                timestamp: _latestBp != null
                    ? dateFormat.format(_latestBp!.recordedAt)
                    : null,
                actionLabel: _latestBp == null
                    ? 'Record reading'
                    : 'Update reading',
                onAction: () {
                  HomeActionSheets.showBloodPressureLogger(
                    context: context,
                    onSaved: (reading) async {
                      await MaternalHealthStorage.saveBloodPressure(reading);
                      if (!mounted) return;
                      setState(() => _latestBp = reading);
                    },
                  );
                },
              ),
              _buildMetricCard(
                icon: Icons.scale_rounded,
                iconColor: MatCareTheme.blushPink,
                title: 'Weight',
                value: _latestWeight?.display ?? 'Not recorded',
                timestamp: _latestWeight != null
                    ? dateFormat.format(_latestWeight!.recordedAt)
                    : null,
                actionLabel: _latestWeight == null
                    ? 'Record weight'
                    : 'Update weight',
                onAction: () {
                  HomeActionSheets.showWeightLogger(
                    context: context,
                    onSaved: (reading) async {
                      await MaternalHealthStorage.saveWeight(reading);
                      if (!mounted) return;
                      setState(() => _latestWeight = reading);
                    },
                  );
                },
              ),
              _buildMetricCard(
                icon: Icons.sentiment_satisfied_rounded,
                iconColor: MatCareTheme.warning,
                title: 'Mood',
                value: _latestMood?.mood ?? 'Not recorded',
                timestamp: _latestMood != null
                    ? dateFormat.format(_latestMood!.recordedAt)
                    : null,
                actionLabel: _latestMood == null ? 'Log mood' : 'Update mood',
                onAction: () {
                  HomeActionSheets.showMoodLogger(
                    context: context,
                    onSaved: (reading) async {
                      await MaternalHealthStorage.saveMood(reading);
                      if (!mounted) return;
                      setState(() => _latestMood = reading);
                    },
                  );
                },
              ),
              _buildMetricCard(
                icon: Icons.healing_rounded,
                iconColor: MatCareTheme.success,
                title: 'Symptoms',
                value: _todaySymptoms != null
                    ? (_todaySymptoms!.symptoms.isEmpty ||
                              _todaySymptoms!.symptoms.contains('None today')
                          ? 'None today'
                          : '${_todaySymptoms!.symptoms.length} logged today')
                    : 'Not recorded',
                timestamp: _todaySymptoms != null
                    ? dateFormat.format(_todaySymptoms!.recordedAt)
                    : null,
                actionLabel: _todaySymptoms == null
                    ? 'Log symptoms'
                    : 'Update symptoms',
                onAction: () {
                  HomeActionSheets.showSymptomsLogger(
                    context: context,
                    onSaved: (log) async {
                      await MaternalHealthStorage.saveSymptoms(log);
                      if (!mounted) return;
                      setState(() => _todaySymptoms = log);
                    },
                  );
                },
              ),
            ];
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final card in cards)
                  SizedBox(width: cardWidth, child: card),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String? timestamp,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final isRecorded = value != 'Not recorded';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onAction,
        borderRadius: BorderRadius.circular(20),
        splashColor: iconColor.withValues(alpha: 0.12),
        highlightColor: iconColor.withValues(alpha: 0.06),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _secondarySurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isRecorded
                  ? iconColor.withValues(alpha: 0.38)
                  : _outline.withValues(alpha: 0.8),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Icon Container + Status Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: iconColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Center(
                      child: Icon(icon, color: iconColor, size: 20),
                    ),
                  ),
                  if (isRecorded)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: MatCareTheme.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: MatCareTheme.success.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: MatCareTheme.success,
                            size: 11,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Logged',
                            style: TextStyle(
                              color: MatCareTheme.success,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: MatCareTheme.blushPink.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: MatCareTheme.blushPink,
                            size: 12,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            'Log',
                            style: TextStyle(
                              color: MatCareTheme.blushPink,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Title
              Text(
                title,
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),

              // Value & Subtitle
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isRecorded ? _text : _muted.withValues(alpha: 0.55),
                  fontWeight: isRecorded ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 15.5,
                  letterSpacing: isRecorded ? -0.2 : 0,
                ),
              ),
              const SizedBox(height: 2),
              if (timestamp != null)
                Text(
                  timestamp,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted.withValues(alpha: 0.65),
                    fontSize: 10,
                  ),
                )
              else
                Text(
                  'Tap to record',
                  style: TextStyle(
                    color: MatCareTheme.subtleTextColor(context),
                    fontSize: 10,
                  ),
                ),

              const SizedBox(height: 12),
              Divider(color: _outline.withValues(alpha: 0.4), height: 1),
              const SizedBox(height: 10),

              // Bottom Action Row
              Row(
                children: [
                  Expanded(
                    child: Text(
                      actionLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isRecorded ? _muted : MatCareTheme.blushPink,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: isRecorded ? _muted : MatCareTheme.blushPink,
                    size: 13,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────── Care Toolkit ──────────────────────────────

  Widget _buildCareToolkitSection() {
    final tools = [
      {
        'title': 'Kick Counter',
        'subtitle': 'Log fetal movement counts',
        'icon': Icons.touch_app_rounded,
        'color': MatCareTheme.primaryPink,
        'action': _showKickCounter,
      },
      {
        'title': 'Symptoms',
        'subtitle': 'Record symptoms to discuss with a clinician',
        'icon': Icons.healing_rounded,
        'color': MatCareTheme.success,
        'action': () {
          HomeActionSheets.showSymptomsLogger(
            context: context,
            onSaved: (log) async {
              await MaternalHealthStorage.saveSymptoms(log);
              if (!mounted) return;
              setState(() => _todaySymptoms = log);
            },
          );
        },
      },
      {
        'title': 'My health summary',
        'subtitle': 'Your saved details on this device',
        'icon': Icons.badge_rounded,
        'color': MatCareTheme.warning,
        'action': () async {
          if (_profile != null) {
            HomeActionSheets.showHealthIdModal(
              context: context,
              profile: _profile!,
            );
          } else {
            await Navigator.of(context).pushNamed('/health-onboarding');
            if (mounted) {
              _loadAllDashboardData();
            }
          }
        },
      },
      {
        'title': 'Birth Checklist',
        'subtitle': 'Prepare essentials & bag',
        'icon': Icons.checklist_rounded,
        'color': MatCareTheme.blushPink,
        'action': () => HomeActionSheets.showBirthChecklistModal(context),
      },
      {
        'title': 'Food Safety & Nutrition',
        'subtitle': 'Scan meals & check pregnancy safe foods',
        'icon': Icons.restaurant_menu_rounded,
        'color': const Color(0xFFE65100),
        'action': () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CalorieScannerScreen()),
          );
        },
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Care tools',
                    style: MatCareTheme.headlineWhite(fontSize: 20)
                        .copyWith(color: _text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Quick access to kick counts, clinic appointments, and health notes.',
                    style: MatCareTheme.bodySecondary.copyWith(color: _muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _secondarySurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.handyman_rounded,
                    size: 12,
                    color: MatCareTheme.blushPink,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    '5 Tools',
                    style: TextStyle(
                      color: MatCareTheme.blushPink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = Responsive.columnsForWidth(
              constraints.maxWidth,
              smallMobile: 1,
              mobile: 2,
              largeMobile: 2,
              tablet: 3,
              desktop: 4,
            );
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tools.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 146,
              ),
              itemBuilder: (context, index) {
            final t = tools[index];
            final color = t['color'] as Color;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: t['action'] as VoidCallback,
                borderRadius: BorderRadius.circular(20),
                splashColor: color.withValues(alpha: 0.15),
                highlightColor: color.withValues(alpha: 0.08),
                child: Ink(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: _secondarySurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: color.withValues(alpha: 0.30),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: color.withValues(alpha: 0.32),
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                t['icon'] as IconData,
                                color: color,
                                size: 20,
                              ),
                            ),
                          ),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                color: color,
                                size: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t['title'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _text,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            t['subtitle'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _muted.withValues(alpha: 0.8),
                              fontSize: 11.5,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
              },
            );
          },
        ),
      ],
    );
  }

  void _showKickCounter() {
    int sessionKicks = 0;
    int secondsElapsed = 0;
    Timer? sessionTimer;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (innerContext, setSheetState) {
          sessionTimer ??= Timer.periodic(const Duration(seconds: 1), (timer) {
            if (sheetContext.mounted) {
              setSheetState(() => secondsElapsed++);
            }
          });

          final mins = (secondsElapsed ~/ 60).toString().padLeft(2, '0');
          final secs = (secondsElapsed % 60).toString().padLeft(2, '0');

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 8,
                bottom: MediaQuery.viewInsetsOf(innerContext).bottom + 28,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Kick counter',
                    style: MatCareTheme.headlineWhite(fontSize: 22)
                        .copyWith(color: _text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Session duration: $mins:$secs',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$sessionKicks',
                    style: const TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w800,
                      color: MatCareTheme.blushPink,
                    ),
                  ),
                  Text(
                    'movements this session',
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 128,
                    height: 128,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        shape: const CircleBorder(),
                        backgroundColor: MatCareTheme.primaryPink,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setSheetState(() => sessionKicks++);
                      },
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.touch_app_rounded, size: 32),
                          SizedBox(height: 4),
                          Text(
                            'TAP TO COUNT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () {
                          setSheetState(() => sessionKicks = 0);
                        },
                        child: const Text('Reset'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.tonal(
                        onPressed: sessionKicks == 0
                            ? null
                            : () async {
                                sessionTimer?.cancel();
                                Navigator.pop(sheetContext);
                                final log = KickCounterLog(
                                  count: sessionKicks,
                                  durationSeconds: secondsElapsed,
                                  recordedAt: DateTime.now(),
                                );
                                await MaternalHealthStorage.saveKickSession(
                                  log,
                                );
                                await MaternalHealthStorage.saveKickCount(
                                  sessionKicks,
                                );
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Saved $sessionKicks kicks in $mins:$secs.',
                                      ),
                                    ),
                                  );
                                }
                              },
                        child: const Text('Save session'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _secondarySurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _outline),
                    ),
                    child: const Text(
                      'This counter saves a personal record and does not assess your baby’s wellbeing. Follow guidance from your maternity care team.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: MatCareTheme.blushPink,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() => sessionTimer?.cancel());
  }

  // ──────────────────────────── Upcoming Appointments ──────────────────────────────

  Widget _buildAppointmentsSection() {
    final fmtDate = DateFormat('EEEE, d MMMM');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Coming up',
              style: MatCareTheme.headlineWhite(fontSize: 20)
                  .copyWith(color: _text),
            ),
            TextButton(
              onPressed: () {
                HomeActionSheets.showAppointmentScheduler(
                  context: context,
                  onSaved: (item) async {
                    await MaternalHealthStorage.saveAppointment(item);
                    final next =
                        await MaternalHealthStorage.getNextAppointment();
                    if (mounted) setState(() => _nextAppointment = next);
                  },
                );
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(64, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                '+ Add',
                style: TextStyle(
                  color: MatCareTheme.accentTextColor(context),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_nextAppointment != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: MatCareTheme.primaryPink.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _nextAppointment!.title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _accentText,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.event_available_rounded,
                      color: MatCareTheme.primaryPink,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  fmtDate.format(_nextAppointment!.dateTime),
                  style: TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                if (_nextAppointment!.provider.trim().isNotEmpty ||
                    _nextAppointment!.facility.trim().isNotEmpty)
                  Text(
                    [
                      _nextAppointment!.provider.trim(),
                      _nextAppointment!.facility.trim(),
                    ].where((value) => value.isNotEmpty).join(' • '),
                    style: MatCareTheme.bodySecondary.copyWith(color: _muted),
                  ),
              ],
            ),
          ),
        ] else ...[
          // Empty state when no appointments exist
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No appointments scheduled',
                  style: TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Stay on top of your care by planning your next antenatal visit.',
                  style: MatCareTheme.bodySecondary.copyWith(color: _muted),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    HomeActionSheets.showAppointmentScheduler(
                      context: context,
                      onSaved: (item) async {
                        await MaternalHealthStorage.saveAppointment(item);
                        final next =
                            await MaternalHealthStorage.getNextAppointment();
                        if (mounted) setState(() => _nextAppointment = next);
                      },
                    );
                  },
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Book Appointment'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MatCareTheme.primaryPink,
                    foregroundColor: MatCareTheme.onAccentColor(context),
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ──────────────────────────── Daily Care Tip ──────────────────────────────

  Widget _buildAiAssistantSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: MatCareTheme.primaryPink.withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MatCareTheme.primaryPink.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome,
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
                      'Have pregnancy questions?',
                      style: TextStyle(
                        color: _text,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Evidence-based education on symptoms, fetal milestones, and questions for your doctor.',
                      style: MatCareTheme.captionText.copyWith(color: _muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _navigateToTab(4), // AI Care tab
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
            label: const Text('Ask MatCare AI'),
            style: ElevatedButton.styleFrom(
              backgroundColor: MatCareTheme.primaryPink,
              foregroundColor: MatCareTheme.onAccentColor(context),
              minimumSize: const Size(double.infinity, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Educational support only. For acute symptoms, use SOS or seek immediate care.',
              style: TextStyle(
                color: _muted.withValues(alpha: 0.7),
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
