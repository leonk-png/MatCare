// Pregnancy timeline and care tools.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/baby_milestone_card.dart';
import 'birth_plan_screen.dart';
import 'calorie_scanner_screen.dart';
import 'postpartum_dashboard_screen.dart';

/// Local-first pregnancy timeline and care tools.
class TrackerScreen extends StatefulWidget {
  const TrackerScreen({
    super.key,
    this.dueDate,
    this.onOpenCareTool,
    this.onOpenFindCare,
    this.onOpenWeeklyDetails,
  });

  final DateTime? dueDate;
  final ValueChanged<String>? onOpenCareTool;
  final VoidCallback? onOpenFindCare;
  final ValueChanged<int>? onOpenWeeklyDetails;

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  static Color get pink => MatCareTheme.primaryPink;
  Color get blush => MatCareTheme.secondarySurfaceColor(context);
  Color get ivory => MatCareTheme.pageColor(context);
  static Color get teal => MatCareTheme.success;
  Color get ink => MatCareTheme.textColor(context);
  Color get muted => MatCareTheme.mutedColor(context);

  DateTime? _userDueDate;
  int? _selectedGrowthWeek;

  DateTime? get activeDueDate => _userDueDate ?? widget.dueDate;

  @override
  void initState() {
    super.initState();
    _loadSavedDueDate();
  }

  @override
  void didUpdateWidget(covariant TrackerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dueDate != widget.dueDate &&
        widget.dueDate != null &&
        _userDueDate == null) {
      setState(() {});
    }
  }

  Future<void> _loadSavedDueDate() async {
    try {
      final profile = await OnboardingStorage.loadProfileDraft();
      if (profile.dueDate != null && mounted) {
        setState(() => _userDueDate = profile.dueDate);
      }
    } catch (_) {}
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final firstDate = now.subtract(const Duration(days: 280));
    final lastDate = now.add(const Duration(days: 300));
    var initialDate = activeDueDate ?? now.add(const Duration(days: 112));
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: MatCareTheme.primaryPink,
              brightness: Theme.of(context).brightness,
              surface: MatCareTheme.surfaceColor(context),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _userDueDate = picked;
      });
      try {
        final profile = await OnboardingStorage.loadProfileDraft();
        await OnboardingStorage.saveProfileDraft(
          profile.copyWith(dueDate: picked),
        );
      } catch (_) {}
    }
  }

  int get currentWeek {
    if (activeDueDate == null) return 4;
    final today = DateUtils.dateOnly(DateTime.now());
    final rawDue = activeDueDate!.toLocal();
    final due = DateTime(rawDue.year, rawDue.month, rawDue.day);
    final lmp = DateTime(due.year, due.month, due.day - 280);
    return (today.difference(lmp).inDays ~/ 7 + 1).clamp(1, 45).toInt();
  }

  int get daysRemaining {
    final rawDue = activeDueDate!.toLocal();
    return DateTime(rawDue.year, rawDue.month, rawDue.day)
        .difference(DateUtils.dateOnly(DateTime.now()))
        .inDays;
  }

  double get progress =>
      (((currentWeek - 1) * 7) / 280).clamp(0.0, 1.0).toDouble();

  String get trimester => currentWeek <= 13
      ? 'First trimester'
      : currentWeek <= 27
      ? 'Second trimester'
      : 'Third trimester';

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.pagePadding(context);
    return ColoredBox(
      color: ivory,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(padding, 18, padding, 28),
          child: ResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                if (activeDueDate == null) ...[
                  const SizedBox(height: 22),
                  _pregnancySetupCard(),
                ] else ...[
                  const SizedBox(height: 22),
                  _progressCard(),
                  const SizedBox(height: 18),
                  _sectionTitle(
                    'Week-by-week growth details',
                    'Changes in your body and baby',
                  ),
                  const SizedBox(height: 12),
                  _weeklyGrowth(),
                ],
                const SizedBox(height: 28),
                _sectionTitle(
                  'Care Tools',
                  'Kick counter, clinic visit notes, and symptom logs',
                ),
                const SizedBox(height: 13),
                _careTools(),
                const SizedBox(height: 28),
                _sectionTitle(
                  'Health Guides',
                  'Antenatal care schedules, nutrition, and birth planning',
                ),
                const SizedBox(height: 13),
                _resourceLibrary(),
                const SizedBox(height: 12),
                _urgentCare(),
                const SizedBox(height: 18),
                Text(
                  'Growth details and care guidance are educational. Your timeline is an estimate from your saved due date; confirm pregnancy dating and care decisions with your maternity clinician.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 11, height: 1.45),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pregnancySetupCard() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: blush,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: MatCareTheme.borderColor(context)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.calendar_month_outlined,
          color: MatCareTheme.primaryPink,
          size: 28,
        ),
        const SizedBox(height: 12),
        Text(
          'Add your due date to see your pregnancy timeline',
          style: MatCareTheme.headlineWhite(fontSize: 18).copyWith(color: ink),
        ),
        const SizedBox(height: 7),
        Text(
          'MatCare will use it to estimate your current week and days remaining. Your date stays on this device.',
          style: MatCareTheme.bodySecondary.copyWith(color: muted),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _pickDueDate,
          icon: const Icon(Icons.edit_calendar_outlined, size: 18),
          label: const Text('Set due date'),
          style: FilledButton.styleFrom(
            backgroundColor: MatCareTheme.primaryPink,
          ),
        ),
      ],
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: MatCareTheme.isLight(context)
                      ? pink.withValues(alpha: 0.12)
                      : pink.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'TIMELINE & MILESTONES',
                  style: TextStyle(
                    color: MatCareTheme.isLight(context)
                        ? pink
                        : const Color(0xFFF7D6E6),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pregnancy Timeline',
                style: TextStyle(
                  color: ink,
                  fontSize: 26,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Estimated fetal development and active care tools.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'Update due date',
          onPressed: _pickDueDate,
          style: IconButton.styleFrom(
            backgroundColor: blush,
            foregroundColor: pink,
          ),
          icon: const Icon(Icons.today_outlined),
        ),
      ],
    ),
  );

  Widget _progressCard() {
    final tri1Progress = (currentWeek / 13).clamp(0.0, 1.0);
    final tri2Progress = currentWeek <= 13
        ? 0.0
        : ((currentWeek - 13) / 14).clamp(0.0, 1.0);
    final tri3Progress = currentWeek <= 27
        ? 0.0
        : ((currentWeek - 27) / 13).clamp(0.0, 1.0);

    final dueDateFormatted = activeDueDate == null
        ? null
        : MaterialLocalizations.of(context).formatMediumDate(activeDueDate!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Row: Circular Week Ring + Pregnancy Summary
        Row(
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: CustomPaint(
                painter: _WeekRingPainter(
                  progress: progress,
                  trackColor: ink.withValues(alpha: 0.12),
                  progressColor: pink,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'WEEK',
                        style: TextStyle(
                          color: muted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        '$currentWeek',
                        style: TextStyle(
                          color: ink,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1.05,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'YOUR PREGNANCY',
                    style: TextStyle(
                      color: pink,
                      fontSize: 10.5,
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    trimester,
                    style: TextStyle(
                      color: ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${(progress * 100).round()}% completed',
                    style: TextStyle(
                      color: muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // 3-Segment Trimester Progress Bar
        Row(
          children: [
            Expanded(
              child: _trimesterSegment(
                fill: tri1Progress,
                isActive: currentWeek <= 13,
                title: '1st',
                weekRange: 'W 1–13',
                align: TextAlign.start,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _trimesterSegment(
                fill: tri2Progress,
                isActive: currentWeek > 13 && currentWeek <= 27,
                title: '2nd',
                weekRange: 'W 14–27',
                align: TextAlign.center,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _trimesterSegment(
                fill: tri3Progress,
                isActive: currentWeek > 27,
                title: '3rd',
                weekRange: 'W 28–40',
                align: TextAlign.end,
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Bottom Stats: Due date & Time to go
        Row(
          children: [
            Expanded(
              child: _statCard(
                icon: Icons.calendar_today_rounded,
                label: 'DUE DATE',
                value: dueDateFormatted ?? 'Set due date',
                isAction: dueDateFormatted == null,
                onTap: _pickDueDate,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                icon: Icons.hourglass_bottom_rounded,
                label: 'TIME TO GO',
                value: daysRemaining < 0
                    ? 'Past due date'
                    : '$daysRemaining days',
                isAction: false,
                onTap: activeDueDate == null ? _pickDueDate : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: muted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'An estimate from your saved due date, not a clinical assessment. Confirm dating with your maternity clinician.',
                style: TextStyle(color: muted, fontSize: 11.5, height: 1.4),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _trimesterSegment({
    required double fill,
    required bool isActive,
    required String title,
    required String weekRange,
    TextAlign align = TextAlign.start,
  }) {
    return Column(
      crossAxisAlignment: align == TextAlign.center
          ? CrossAxisAlignment.center
          : align == TextAlign.end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              Container(
                height: 5,
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              FractionallySizedBox(
                widthFactor: fill,
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: pink,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: align,
          style: TextStyle(
            color: isActive ? ink : muted,
            fontSize: 11,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          weekRange,
          textAlign: align,
          style: TextStyle(
            color: isActive ? ink : muted.withValues(alpha: 0.75),
            fontSize: 10.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required bool isAction,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            color: MatCareTheme.isLight(context)
                ? MatCareTheme.surfaceColor(context)
                : const Color(0xFF281222),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isAction
                  ? pink.withValues(alpha: 0.45)
                  : MatCareTheme.borderColor(context).withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: pink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: pink, size: 17),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: muted,
                        fontSize: 9.5,
                        letterSpacing: 0.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (isAction)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, color: pink, size: 14),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: pink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _weeklyGrowth() {
    final week = (_selectedGrowthWeek ?? currentWeek).clamp(4, 40).toInt();
    final motherChanges = week <= 13
        ? 'Hormonal changes may bring tiredness, nausea, breast tenderness, or changes in appetite. Your body is adapting to support the pregnancy; experiences differ from person to person.'
        : week <= 27
        ? 'Your abdomen may become more noticeable as your uterus grows. Some people notice more energy, changing appetite, back discomfort, or the first movements; timing and sensations vary.'
        : 'As your baby grows, you may feel more pressure, back discomfort, or changes in sleep and movement patterns. Your comfort and symptoms can vary; ask your maternity team about anything concerning.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BabyMilestoneCard(week: week, key: ValueKey(week)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: blush,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MatCareTheme.borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Previous week',
                    onPressed: week > 4
                        ? () => setState(() => _selectedGrowthWeek = week - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text(
                    'Week $week',
                    style: MatCareTheme.tileLabel.copyWith(color: ink),
                  ),
                  IconButton(
                    tooltip: 'Next week',
                    onPressed: week < 40
                        ? () => setState(() => _selectedGrowthWeek = week + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _changeSection(
                icon: Icons.favorite_outline_rounded,
                title: 'Changes in your body',
                detail: motherChanges,
              ),
              const SizedBox(height: 12),
              Text(
                'These are general educational details, not a personal assessment. Pregnancy experiences vary; discuss individual questions or concerns with your maternity clinician.',
                style: TextStyle(color: muted, fontSize: 11, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _changeSection({
    required IconData icon,
    required String title,
    required String detail,
    List<String> bullets = const [],
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, color: pink, size: 20),
          const SizedBox(width: 8),
          Text(title, style: MatCareTheme.tileLabel.copyWith(color: ink)),
        ],
      ),
      const SizedBox(height: 7),
      Text(detail, style: TextStyle(color: ink, fontSize: 13, height: 1.5)),
      for (final bullet in bullets)
        Padding(
          padding: const EdgeInsets.only(top: 7, left: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: TextStyle(color: pink, fontSize: 13)),
              Expanded(
                child: Text(
                  bullet,
                  style: TextStyle(color: ink, fontSize: 12.5, height: 1.45),
                ),
              ),
            ],
          ),
        ),
    ],
  );
  Widget _sectionTitle(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(
          color: ink,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -.3,
        ),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: TextStyle(color: muted, fontSize: 12.5)),
    ],
  );

  Widget _careTools() {
    final tools = [
      _Tool(
        'Symptoms & Mood',
        'Check in with yourself',
        Icons.spa_rounded,
        MatCareTheme.accentTextColor(context),
        blush,
      ),
      _Tool(
        'My health summary',
        'See saved details on this device',
        Icons.badge_rounded,
        teal,
        blush,
      ),
      _Tool(
        'Birth Checklist',
        'Prepare for delivery',
        Icons.checklist_rounded,
        MatCareTheme.warning,
        blush,
      ),
      _Tool(
        'Calorie Scanner',
        'Scan meals & track nutrition',
        Icons.restaurant_menu_rounded,
        const Color(0xFFE65100),
        blush,
      ),
      _Tool(
        'Birth Plan',
        'Interactive preferences & PDF',
        Icons.assignment_outlined,
        MatCareTheme.primaryPink,
        blush,
      ),
      _Tool(
        'Fourth Trimester',
        'Postpartum recovery & baby tracker',
        Icons.family_restroom_rounded,
        teal,
        blush,
      ),
    ];
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = Responsive.columnsForWidth(
          constraints.maxWidth,
          smallMobile: 1,
          mobile: 2,
          largeMobile: 2,
          tablet: 3,
          desktop: 3,
        );
        final tileWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: tools
              .map(
                (tool) => SizedBox(
                  width: tileWidth,
                  child: Semantics(
                button: true,
                label: '${tool.title}. ${tool.description}',
                child: InkWell(
                  onTap: () {
                    if (tool.title == 'Calorie Scanner') {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CalorieScannerScreen(),
                        ),
                      );
                    } else if (tool.title == 'Birth Plan') {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const BirthPlanScreen(),
                        ),
                      );
                    } else if (tool.title == 'Fourth Trimester') {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PostpartumDashboardScreen(),
                        ),
                      );
                    } else if (widget.onOpenCareTool != null) {
                      widget.onOpenCareTool!(tool.title);
                    } else {
                      _message('Open Health to use ${tool.title}.');
                    }
                  },
                  borderRadius: BorderRadius.circular(19),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 137),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: blush,
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: MatCareTheme.borderColor(context),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: tool.background,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(tool.icon, color: tool.color, size: 21),
                        ),
                        const SizedBox(height: 13),
                        Text(
                          tool.title,
                          style: TextStyle(
                            color: ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          tool.description,
                          style: TextStyle(
                            color: muted,
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
        );
      },
    );
  }

  Widget _resourceLibrary() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: blush,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: MatCareTheme.borderColor(context)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Care guidance',
          style: MatCareTheme.tileLabel.copyWith(color: ink),
        ),
        const SizedBox(height: 7),
        Text(
          'Keep antenatal appointments and bring questions about your health, medicines, tests, and any symptoms to your maternity care team. Recommendations can vary with your health and pregnancy.',
          style: MatCareTheme.bodySecondary.copyWith(color: muted),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () {
            if (widget.onOpenCareTool != null) {
              widget.onOpenCareTool!.call('AI Care');
            } else {
              Navigator.of(context).pushNamed('/ai-care');
            }
          },
          icon: const Icon(Icons.chat_bubble_outline),
          label: const Text('Explore care guidance'),
        ),
      ],
    ),
  );
  Widget _urgentCare() => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: MatCareTheme.emergency.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: MatCareTheme.emergency.withValues(alpha: .35)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.health_and_safety_outlined,
              color: MatCareTheme.emergency,
              size: 22,
            ),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Need urgent help?',
                style: TextStyle(
                  color: ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          'MatCare is not an emergency service. If you think you may need urgent help, contact local emergency services or seek immediate in-person care.',
          style: TextStyle(color: ink, fontSize: 12, height: 1.55),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: _openEmergency,
                icon: const Icon(Icons.emergency_outlined, size: 18),
                label: const Text('Open Emergency SOS'),
                style: FilledButton.styleFrom(
                  backgroundColor: MatCareTheme.emergency,
                  minimumSize: const Size(0, 46),
                ),
              ),
              TextButton.icon(
                onPressed: _openFindCare,
                icon: const Icon(Icons.location_on_outlined, size: 18),
                label: const Text('Find care near me'),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _openFindCare() {
    final callback = widget.onOpenFindCare;
    if (callback != null) {
      callback();
    } else {
      Navigator.of(context).pushNamed('/find-care');
    }
  }

  void _openEmergency() => Navigator.of(context).pushNamed('/sos');
}

class _Tool {
  const _Tool(
    this.title,
    this.description,
    this.icon,
    this.color,
    this.background,
  );
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final Color background;
}

class _WeekRingPainter extends CustomPainter {
  const _WeekRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 5.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      final progressPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * clamped,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeekRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}
