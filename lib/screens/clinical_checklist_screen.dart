import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/prenatal_clinical_tests_data.dart';
import '../models/maternal_health_data.dart';
import '../models/prenatal_clinical_test.dart';
import '../services/clinical_checklist_storage.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../utils/pregnancy_timeline.dart';
import 'birth_plan_screen.dart';

/// Screen for the Trimester-Guided Clinical Prenatal Checklist.
/// Connects gestational week with recommended prenatal tests, screenings,
/// and milestones according to clinical obstetrics guidelines.
class ClinicalChecklistScreen extends StatefulWidget {
  const ClinicalChecklistScreen({super.key, this.pregnancyWeek});

  final int? pregnancyWeek;

  @override
  State<ClinicalChecklistScreen> createState() => _ClinicalChecklistScreenState();
}

class _ClinicalChecklistScreenState extends State<ClinicalChecklistScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentWeek = 12;
  bool _loading = true;
  Set<String> _completedTestIds = <String>{};
  Map<String, String> _completionDates = <String, String>{};
  final Set<String> _expandedTestIds = <String>{};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    int week = widget.pregnancyWeek ?? 12;
    try {
      final profile = await OnboardingStorage.loadProfileDraft();
      final timeline = pregnancyTimelineFor(profile);
      if (timeline != null && timeline.week > 0) {
        week = timeline.week;
      }
    } catch (_) {}

    final completed = await ClinicalChecklistStorage.getCompletedTestIds();
    final dates = await ClinicalChecklistStorage.getCompletionDates();

    if (mounted) {
      setState(() {
        _currentWeek = week;
        _completedTestIds = completed;
        _completionDates = dates;
        _loading = false;
      });
    }
  }

  Future<void> _toggleTest(String testId) async {
    final nextState = !_completedTestIds.contains(testId);
    HapticFeedback.lightImpact();
    setState(() {
      if (nextState) {
        _completedTestIds.add(testId);
        _completionDates[testId] = DateTime.now().toIso8601String();
      } else {
        _completedTestIds.remove(testId);
        _completionDates.remove(testId);
      }
    });
    await ClinicalChecklistStorage.setTestCompleted(testId, nextState);
  }

  Future<void> _addTestToAppointments(PrenatalClinicalTest test) async {
    final now = DateTime.now();
    final appointment = AppointmentItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: test.title,
      provider: 'OB/GYN or Midwife',
      facility: 'Maternity Clinic',
      dateTime: now.add(const Duration(days: 7)),
      notes: test.shortDescription,
    );
    await MaternalHealthStorage.saveAppointment(appointment);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added "${test.title}" to your appointments'),
        backgroundColor: MatCareTheme.successText,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<PrenatalClinicalTest> _filteredTests(int tabIndex) {
    switch (tabIndex) {
      case 0: // All
        return PrenatalClinicalTestsData.allTests;
      case 1: // Due Now
        final due = PrenatalClinicalTestsData.getTestsForWeek(_currentWeek);
        return due.isNotEmpty ? due : PrenatalClinicalTestsData.getUpcomingTests(_currentWeek);
      case 2: // 1st Trimester
        return PrenatalClinicalTestsData.getTestsForTrimester(PrenatalTrimester.first);
      case 3: // 2nd Trimester
        return PrenatalClinicalTestsData.getTestsForTrimester(PrenatalTrimester.second);
      case 4: // 3rd Trimester
        return PrenatalClinicalTestsData.getTestsForTrimester(PrenatalTrimester.third);
      default:
        return PrenatalClinicalTestsData.allTests;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = MatCareTheme.textColor(context);
    final surfaceColor = MatCareTheme.surfaceColor(context);
    final borderColor = MatCareTheme.borderColor(context);
    final mutedColor = MatCareTheme.mutedColor(context);

    if (_loading) {
      return Scaffold(
        backgroundColor: MatCareTheme.pageColor(context),
        appBar: AppBar(title: const Text('Clinical Prenatal Checklist')),
        body: Center(
          child: CircularProgressIndicator(color: MatCareTheme.primaryPink),
        ),
      );
    }

    final totalTests = PrenatalClinicalTestsData.allTests.length;
    final completedCount = _completedTestIds.length;
    final progressPercent = (completedCount / totalTests).clamp(0.0, 1.0);
    final currentTrimester = PrenatalTrimester.fromWeek(_currentWeek);
    final dueNowTests = PrenatalClinicalTestsData.getTestsForWeek(_currentWeek);

    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      appBar: AppBar(
        backgroundColor: MatCareTheme.pageColor(context),
        elevation: 0,
        title: Text(
          'Prenatal Clinical Tests',
          style: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: MatCareTheme.primaryPink,
          unselectedLabelColor: mutedColor,
          indicatorColor: MatCareTheme.primaryPink,
          tabs: [
            Tab(text: 'All ($totalTests)'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Due Now'),
                  if (dueNowTests.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: MatCareTheme.primaryPink,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${dueNowTests.length}',
                        style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Tab(text: '1st Trimester'),
            const Tab(text: '2nd Trimester'),
            const Tab(text: '3rd Trimester'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Header Summary Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: MatCareTheme.primaryPink.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'WEEK $_currentWeek',
                            style: TextStyle(
                              color: MatCareTheme.primaryPink,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          currentTrimester.shortName,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$completedCount of $totalTests Done (${(progressPercent * 100).toInt()}%)',
                      style: TextStyle(
                        color: MatCareTheme.successText,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progressPercent,
                    minHeight: 7,
                    backgroundColor: MatCareTheme.secondarySurfaceColor(context),
                    color: MatCareTheme.successText,
                  ),
                ),
                if (dueNowTests.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MatCareTheme.primaryPink.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: MatCareTheme.primaryPink.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.event_available_rounded, size: 20, color: MatCareTheme.primaryPink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Recommended for your current week: ${dueNowTests.map((t) => t.title).join(", ")}.',
                            style: TextStyle(
                              fontSize: 12,
                              color: textColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Tab Bar View with Tests
          Expanded(
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (ctx, _) {
                final tests = _filteredTests(_tabController.index);
                if (tests.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, size: 48, color: MatCareTheme.successText),
                        const SizedBox(height: 12),
                        Text(
                          'No tests due in this category',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                        ),
                      ],
                    ),
                  );
                }

                return ResponsiveContent(
                  maxWidth: 820,
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.pagePadding(context),
                      vertical: 12,
                    ),
                    physics: const BouncingScrollPhysics(),
                    itemCount: tests.length,
                    itemBuilder: (ctx, index) {
                      final test = tests[index];
                      final isCompleted = _completedTestIds.contains(test.id);
                      final isExpanded = _expandedTestIds.contains(test.id);
                      return _buildTestCard(context, test, isCompleted, isExpanded);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestCard(
    BuildContext context,
    PrenatalClinicalTest test,
    bool isCompleted,
    bool isExpanded,
  ) {
    final textColor = MatCareTheme.textColor(context);
    final surfaceColor = MatCareTheme.surfaceColor(context);
    final borderColor = MatCareTheme.borderColor(context);
    final mutedColor = MatCareTheme.mutedColor(context);
    final isDueNow = test.isDueInWeek(_currentWeek);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDueNow
              ? MatCareTheme.primaryPink.withValues(alpha: 0.7)
              : isCompleted
                  ? MatCareTheme.successText.withValues(alpha: 0.4)
                  : borderColor,
          width: isDueNow ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Checkbox + Title + Week Pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.scale(
                  scale: 1.15,
                  child: Checkbox(
                    value: isCompleted,
                    activeColor: MatCareTheme.successText,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    onChanged: (_) => _toggleTest(test.id),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isDueNow
                                  ? MatCareTheme.primaryPink.withValues(alpha: 0.15)
                                  : MatCareTheme.secondarySurfaceColor(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              test.weekRangeLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isDueNow ? MatCareTheme.primaryPink : mutedColor,
                              ),
                            ),
                          ),
                          if (test.isKeyMilestone) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF57C00).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.star_rounded, size: 12, color: Color(0xFFF57C00)),
                                  SizedBox(width: 2),
                                  Text(
                                    'KEY TEST',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFF57C00),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        test.title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                          decoration: isCompleted ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Short Description
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Text(
                test.shortDescription,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: textColor.withValues(alpha: 0.85),
                ),
              ),
            ),

            if (isCompleted && _completionDates.containsKey(test.id)) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 44),
                child: Text(
                  'Completed on ${DateFormat('d MMM yyyy').format(DateTime.tryParse(_completionDates[test.id]!) ?? DateTime.now())}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: MatCareTheme.successText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            // Expandable details section
            if (isExpanded) ...[
              const SizedBox(height: 14),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 12),

              // Clinical Rationale
              _detailRow(
                icon: Icons.biotech_rounded,
                color: MatCareTheme.primaryPink,
                title: 'Clinical Purpose: ',
                content: test.clinicalRationale,
                textColor: textColor,
              ),
              const SizedBox(height: 10),

              // What to expect
              _detailRow(
                icon: Icons.info_outline_rounded,
                color: const Color(0xFF0288D1),
                title: 'What to Expect: ',
                content: test.whatToExpect,
                textColor: textColor,
              ),

              if (test.questionsForDoctor.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Questions to ask your clinician:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: MatCareTheme.primaryPink,
                  ),
                ),
                const SizedBox(height: 6),
                ...test.questionsForDoctor.map(
                  (q) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ', style: TextStyle(color: MatCareTheme.primaryPink, fontWeight: FontWeight.bold)),
                        Expanded(
                          child: Text(
                            q,
                            style: TextStyle(fontSize: 12, color: textColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),
              // Action Buttons: Interactive Birth Plan & Add to appointments
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (test.id == 'birth_plan_review')
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: MatCareTheme.primaryPink,
                      ),
                      icon: const Icon(Icons.assignment_outlined, size: 16),
                      label: const Text('Open Birth Plan Builder', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const BirthPlanScreen()),
                        );
                      },
                    ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: MatCareTheme.primaryPink,
                    ),
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text('Add to Clinic Calendar', style: TextStyle(fontSize: 12)),
                    onPressed: () => _addTestToAppointments(test),
                  ),
                ],
              ),
            ],

            // Expand / Collapse Footer
            const SizedBox(height: 6),
            InkWell(
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedTestIds.remove(test.id);
                  } else {
                    _expandedTestIds.add(test.id);
                  }
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      isExpanded ? 'Hide clinical details' : 'View guidelines & questions',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: mutedColor),
                    ),
                    Icon(
                      isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: mutedColor,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               required Color color,
    required String title,
    required String content,
    required Color textColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(fontSize: 12.5, height: 1.35, color: textColor),
              children: [
                TextSpan(
                  text: title,
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
                ),
                TextSpan(text: content),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
