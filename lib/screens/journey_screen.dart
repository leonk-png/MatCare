// lib/screens/tracker_screen.dart
//
// MatCare: Tracker tab (week-by-week pregnancy tracker, care tools, resources)
//
// WHERE THIS GOES: lib/screens/ (the relative imports below assume that).
//
// PROJECT BINDINGS: I have not seen the contents of the four project files
// imported below, so I did not guess their class or method names. The imports
// are kept, and every place that should use them is marked "BIND:". Until
// those are filled in, the screen runs on the local fallbacks in this file.
// The ignore comment below can be deleted once all four imports are used.
//
//   BIND: app_theme.dart          -> replace the MC color/font constants
//   BIND: pregnancy_timeline.dart -> replace PregnancyProfile date math
//   BIND: onboarding_storage.dart -> load the saved due date in the repository
//   BIND: ai_assistant_service.dart -> optional "Ask AI Care" hook (onAskAi)
//
// CONTENT: all week data, resources, warning signs and links are DEVELOPMENT
// PLACEHOLDERS needing clinical and Kenya-specific review. Emergency numbers
// and URLs are intentionally not filled in.

// ignore_for_file: unused_import

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/weekly_milestones.dart';
import '../screens/companion_view_screen.dart';
import '../services/ai_assistant_service.dart';
import '../services/companion_share_service.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/pregnancy_timeline.dart';
import '../widgets/baby_milestone_card.dart';

/// MatCare Tracker screen starter.
/// Connect the callbacks and replace demo pregnancy content with your saved data.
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
  static Color get blush => MatCareTheme.tintedSurface;
  static Color get ivory => MatCareTheme.background;
  static Color get teal => MatCareTheme.success;
  static Color get ink => MatCareTheme.mainText;
  static Color get muted => MatCareTheme.secondaryText;

  int selectedWeek = 24;
  int selectedTab = 0;
  DateTime? _userDueDate;

  DateTime? get activeDueDate => _userDueDate ?? widget.dueDate;

  @override
  void initState() {
    super.initState();
    _loadSavedDueDate();
  }

  Future<void> _loadSavedDueDate() async {
    try {
      final profile = await OnboardingStorage.loadProfileDraft();
      if (profile.dueDate != null && mounted) {
        setState(() {
          _userDueDate = profile.dueDate;
          selectedWeek = currentWeek.clamp(4, 40);
        });
      }
    } catch (_) {}
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initialDate = activeDueDate ?? now.add(const Duration(days: 112));
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now.subtract(const Duration(days: 280)),
      lastDate: now.add(const Duration(days: 300)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: MatCareTheme.primaryPink,
              onPrimary: MatCareTheme.white,
              surface: MatCareTheme.cardSurface,
              onSurface: MatCareTheme.white,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: MatCareTheme.cardSurface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _userDueDate = picked;
        selectedWeek = currentWeek.clamp(4, 40);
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
    if (activeDueDate == null) return 24; // Demo fallback only.
    final today = DateUtils.dateOnly(DateTime.now());
    final due = DateUtils.dateOnly(activeDueDate!);
    final lmp = due.subtract(const Duration(days: 280));
    return (today.difference(lmp).inDays ~/ 7 + 1).clamp(1, 45).toInt();
  }

  int get daysRemaining {
    if (activeDueDate == null) return 112; // Demo fallback only.
    return DateUtils.dateOnly(activeDueDate!)
        .difference(DateUtils.dateOnly(DateTime.now()))
        .inDays;
  }

  double get progress =>
      (((selectedWeek - 1) * 7) / 280).clamp(0.0, 1.0).toDouble();

  String get trimester => selectedWeek <= 13
      ? 'First trimester'
      : selectedWeek <= 27
      ? 'Second trimester'
      : 'Third trimester';

  String get babySize {
    // Illustrative placeholder only. Replace with reviewed week-by-week content.
    if (selectedWeek < 12) return 'lime';
    if (selectedWeek < 16) return 'avocado';
    if (selectedWeek < 20) return 'banana';
    if (selectedWeek < 24) return 'corn';
    if (selectedWeek < 28) return 'papaya';
    if (selectedWeek < 32) return 'coconut';
    if (selectedWeek < 36) return 'pineapple';
    return 'small pumpkin';
  }

  void changeWeek(int value) =>
      setState(() => selectedWeek = value.clamp(4, 40).toInt());

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = width < 360 ? 16.0 : 20.0;
    return ColoredBox(
      color: ivory,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(padding, 18, padding, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 22),
              _progressCard(),
              const SizedBox(height: 25),
              _weekSelector(),
              const SizedBox(height: 16),
              _babyCard(),
              const SizedBox(height: 24),
              _educationSection(),
              const SizedBox(height: 28),
              _sectionTitle('Your Care Tools', 'Small steps, thoughtful care'),
              const SizedBox(height: 13),
              _careTools(width, padding),
              const SizedBox(height: 28),
              _sectionTitle('Helpful Resources', 'Guidance for your journey'),
              const SizedBox(height: 13),
              _resource(
                'Preparing for your antenatal visit',
                'CARE GUIDE · 4 MIN READ',
                Icons.event_note_rounded,
                blush,
                pink,
              ),
              _resource(
                'Everyday nutrition and hydration',
                'WELLNESS · 3 MIN READ',
                Icons.local_dining_rounded,
                MatCareTheme.tintedSurface,
                teal,
              ),
              _resource(
                'Getting ready for birth',
                'PREPARATION · 5 MIN READ',
                Icons.child_friendly_rounded,
                blush,
                MatCareTheme.blushPink,
              ),
              const SizedBox(height: 12),
              _urgentCare(),
              const SizedBox(height: 18),
              Text(
                'MatCare shares general educational information and does not replace advice from your healthcare provider.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 11, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Pregnancy Journey',
              style: TextStyle(
                color: ink,
                fontSize: 25,
                height: 1.18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
            SizedBox(height: 7),
            Text(
              'Every week brings something beautiful.',
              style: TextStyle(color: muted, fontSize: 13.5),
            ),
          ],
        ),
      ),
      IconButton.filled(
        tooltip: 'Share with partner',
        onPressed: _showShareSheet,
        style: IconButton.styleFrom(
          backgroundColor: blush,
          foregroundColor: pink,
        ),
        icon: Icon(Icons.share_rounded),
      ),
      const SizedBox(width: 8),
      IconButton.filled(
        tooltip: 'Pregnancy calendar',
        onPressed: () => changeWeek(currentWeek),
        style: IconButton.styleFrom(
          backgroundColor: blush,
          foregroundColor: pink,
        ),
        icon: Icon(Icons.calendar_month_rounded),
      ),
    ],
  );

  Future<void> _showShareSheet() async {
    final nameController = TextEditingController();
    bool generating = false;
    String? generatedUrl;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MatCareTheme.inputSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: MatCareTheme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Row(children: [
                Icon(Icons.people_alt_rounded, color: pink, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Share with Partner / Family',
                  style: TextStyle(
                    color: MatCareTheme.mainText,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                'Generate a read-only link so your partner or support person can follow your journey.',
                style: TextStyle(
                  color: MatCareTheme.secondaryText,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              // Name field
              TextField(
                controller: nameController,
                style: TextStyle(color: MatCareTheme.mainText),
                decoration: InputDecoration(
                  hintText: "Companion's name (optional)",
                  hintStyle: TextStyle(color: MatCareTheme.secondaryText),
                  filled: true,
                  fillColor: MatCareTheme.tintedSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.person_outline, color: MatCareTheme.secondaryText),
                ),
              ),
              const SizedBox(height: 16),
              if (generatedUrl != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: MatCareTheme.tintedSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                        generatedUrl!,
                        style: TextStyle(
                          color: MatCareTheme.secondaryText,
                          fontSize: 11,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.copy_rounded, color: pink, size: 20),
                      tooltip: 'Copy link',
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: generatedUrl!),
                        );
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('Link copied!')),
                          );
                        }
                      },
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                // Preview in app
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    final snap = CompanionShareService.decode(
                      generatedUrl!.replaceFirst('matcare://companion?token=', ''),
                    );
                    if (snap != null && context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => CompanionViewScreen(snapshot: snap),
                        ),
                      );
                    }
                  },
                  icon: Icon(Icons.visibility_rounded),
                  label: const Text('Preview companion view'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pink,
                    side: BorderSide(color: pink.withValues(alpha: .3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              // Generate / Copy button
              FilledButton.icon(
                onPressed: generating
                    ? null
                    : () async {
                        setSheet(() => generating = true);
                        final dueDateStr = activeDueDate == null
                            ? ''
                            : '${activeDueDate!.day} ${_monthName(activeDueDate!.month)} ${activeDueDate!.year}';
                        final token = await CompanionShareService.generateToken(
                          week: selectedWeek,
                          dueDate: dueDateStr,
                          bagItems: const [
                            'Clinic card / records',
                            'Baby clothes and blanket',
                            'Mum\'s comfortable clothes',
                          ],
                          packedItems: const {'Clinic card / records'},
                          appointments: const [],
                          companionName: nameController.text.trim(),
                        );
                        final url = CompanionShareService.shareUrl(token);
                        await Clipboard.setData(ClipboardData(text: url));
                        setSheet(() {
                          generating = false;
                          generatedUrl = url;
                        });
                      },
                icon: generating
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: MatCareTheme.mainText,
                        ),
                      )
                    : Icon(generatedUrl == null
                        ? Icons.link_rounded
                        : Icons.refresh_rounded),
                label: Text(
                  generating
                      ? 'Generating...'
                      : generatedUrl == null
                          ? 'Generate & Copy Link'
                          : 'Regenerate Link',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: pink,
                  foregroundColor: MatCareTheme.mainText,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _monthName(int month) => const [
        '',
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][month];

  Widget _progressCard() {
    final tri1Progress = (selectedWeek / 13).clamp(0.0, 1.0);
    final tri2Progress = selectedWeek <= 13
        ? 0.0
        : ((selectedWeek - 13) / 14).clamp(0.0, 1.0);
    final tri3Progress = selectedWeek <= 27
        ? 0.0
        : ((selectedWeek - 27) / 13).clamp(0.0, 1.0);

    final dueDateFormatted = activeDueDate == null
        ? null
        : MaterialLocalizations.of(context).formatMediumDate(activeDueDate!);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF33192A),
            Color(0xFF220C1C),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: MatCareTheme.border.withValues(alpha: 0.5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: pink.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Heart Icon + Title + Percentage
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: pink.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: pink.withValues(alpha: 0.3),
                    width: 1.2,
                  ),
                ),
                child: Icon(Icons.favorite_rounded, color: pink, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR PREGNANCY',
                      style: TextStyle(
                        color: MatCareTheme.blushPink,
                        fontSize: 10.5,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Week $selectedWeek · $trimester',
                      style: const TextStyle(
                        color: MatCareTheme.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      color: pink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'COMPLETED',
                    style: TextStyle(
                      color: muted,
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 3-Segment Trimester Progress Bar
          Row(
            children: [
              Expanded(
                child: _trimesterSegment(
                  fill: tri1Progress,
                  isActive: selectedWeek <= 13,
                  title: '1st Trimester',
                  weekRange: 'W 1–13',
                  align: TextAlign.start,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _trimesterSegment(
                  fill: tri2Progress,
                  isActive: selectedWeek > 13 && selectedWeek <= 27,
                  title: '2nd Trimester',
                  weekRange: 'W 14–27',
                  align: TextAlign.center,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _trimesterSegment(
                  fill: tri3Progress,
                  isActive: selectedWeek > 27,
                  title: '3rd Trimester',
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
        ],
      ),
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
          borderRadius: BorderRadius.circular(5),
          child: Stack(
            children: [
              Container(
                height: 7,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              FractionallySizedBox(
                widthFactor: fill,
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [pink, MatCareTheme.blushPink],
                    ),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        Text(
          title,
          textAlign: align,
          style: TextStyle(
            color: isActive ? MatCareTheme.white : muted,
            fontSize: 10.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          weekRange,
          textAlign: align,
          style: TextStyle(
            color: isActive
                ? MatCareTheme.blushPink
                : muted.withValues(alpha: 0.65),
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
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
            color: const Color(0xFF281222),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isAction
                  ? pink.withValues(alpha: 0.45)
                  : MatCareTheme.border.withValues(alpha: 0.45),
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
                        style: const TextStyle(
                          color: MatCareTheme.white,
                          fontSize: 12.5,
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

  Widget _weekSelector() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'Explore each week',
              style: TextStyle(
                color: ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (selectedWeek != currentWeek.clamp(4, 40))
            TextButton(
              onPressed: () => changeWeek(currentWeek),
              child: Text('This week', style: TextStyle(color: pink)),
            ),
        ],
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 54,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 37,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final week = index + 4;
            final active = week == selectedWeek;
            final isCurrent = week == currentWeek;
            return Semantics(
              button: true,
              selected: active,
              label: 'Week $week${isCurrent ? ', current week' : ''}',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => changeWeek(week),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 49,
                  decoration: BoxDecoration(
                    color: active
                        ? pink
                        : week < currentWeek
                        ? blush
                        : MatCareTheme.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: active
                          ? pink
                          : isCurrent
                          ? pink.withValues(alpha: .45)
                          : MatCareTheme.border,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$week',
                      style: TextStyle(
                        color: active ? MatCareTheme.white : ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );

  Widget _babyCard() => GestureDetector(
    onHorizontalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      if (velocity < -80 && selectedWeek < 40) changeWeek(selectedWeek + 1);
      if (velocity > 80 && selectedWeek > 4) changeWeek(selectedWeek - 1);
    },
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: child,
      ),
      child: BabyMilestoneCard(
        key: ValueKey(selectedWeek),
        week: selectedWeek,
        onPrevious: selectedWeek > 4 ? () => changeWeek(selectedWeek - 1) : null,
        onNext: selectedWeek < 40 ? () => changeWeek(selectedWeek + 1) : null,
      ),
    ),
  );


  Widget _educationSection() {
    const names = [
      "Baby's Growth",
      "Mom's Body",
      "Nutrition & Care",
      "Weekly Insights",
    ];
    const icons = [
      Icons.child_friendly_rounded,
      Icons.favorite_border_rounded,
      Icons.spa_outlined,
      Icons.lightbulb_outline_rounded,
    ];
    const info = [
      'Your baby’s brain, organs, bones and senses develop in stages. The size comparison is only illustrative; your antenatal team can explain how your pregnancy is progressing.',
      'Your body may change week to week, including energy, sleep, appetite and movement. Gentle activity, rest and routine antenatal checks can support your wellbeing; ask your clinician about symptoms that concern you.',
      'Aim for varied meals, safe drinking water and regular fluids. Follow your clinician’s advice on supplements and food safety, and ask for local options if nausea or appetite makes eating difficult.',
      'See this week’s practical reminders, topics to raise at your next visit and signs that need prompt medical advice. These notes are general and do not replace care from your maternity team.',
    ];
    final colors = [pink, MatCareTheme.blushPink, teal, MatCareTheme.warning];
    final backgrounds = [
      blush,
      MatCareTheme.tintedSurface,
      MatCareTheme.tintedSurface,
      MatCareTheme.tintedSurface,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'This week, together',
          style: TextStyle(
            color: ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(
              names.length,
              (i) => Padding(
                padding: EdgeInsets.only(right: i == names.length - 1 ? 0 : 8),
                child: ChoiceChip(
                  selected: selectedTab == i,
                  label: Text(names[i]),
                  avatar: Icon(
                    icons[i],
                    size: 15,
                    color: selectedTab == i ? MatCareTheme.white : muted,
                  ),
                  labelStyle: TextStyle(
                    color: selectedTab == i ? MatCareTheme.white : muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                  selectedColor: pink,
                  backgroundColor: MatCareTheme.tintedSurface,
                  side: BorderSide(
                    color: selectedTab == i ? pink : MatCareTheme.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  onSelected: (_) => setState(() => selectedTab = i),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Container(
            key: ValueKey(selectedTab),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MatCareTheme.tintedSurface,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: MatCareTheme.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: backgrounds[selectedTab],
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icons[selectedTab], color: colors[selectedTab]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        names[selectedTab],
                        style: TextStyle(
                          color: ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        info[selectedTab],
                        style: TextStyle(
                          color: muted,
                          fontSize: 12.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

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

  Widget _careTools(double screenWidth, double padding) {
    final tools = [
      _Tool(
        'Symptoms & Mood',
        'Check in with yourself',
        Icons.spa_rounded,
        MatCareTheme.blushPink,
        MatCareTheme.tintedSurface,
      ),
      _Tool(
        'My Health ID',
        'Keep details close',
        Icons.badge_rounded,
        teal,
        MatCareTheme.tintedSurface,
      ),
      _Tool(
        'Birth Checklist',
        'Prepare for delivery',
        Icons.checklist_rounded,
        MatCareTheme.warning,
        MatCareTheme.tintedSurface,
      ),
    ];
    final gap = 12.0;
    final tileWidth = (screenWidth - (padding * 2) - gap) / 2;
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
                    if (widget.onOpenCareTool != null) {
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
                      color: MatCareTheme.tintedSurface,
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: MatCareTheme.border),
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
  }

  Widget _resource(
    String title,
    String meta,
    IconData icon,
    Color background,
    Color iconColor,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      onTap: () => _showResource(title),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: MatCareTheme.tintedSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MatCareTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 47,
              height: 47,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meta,
                    style: TextStyle(
                      color: muted,
                      fontSize: 9,
                      letterSpacing: .7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: TextStyle(
                      color: ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: muted),
          ],
        ),
      ),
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
                'When to seek urgent care',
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
          'Seek prompt medical attention for warning signs such as heavy bleeding, severe headache or blurred vision, severe abdominal pain, fever, leaking fluid, convulsions, or reduced or absent baby movement.',
          style: TextStyle(color: ink, fontSize: 12, height: 1.55),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _openFindCare,
            icon: Icon(Icons.location_on_outlined, size: 18),
            label: Text('Find care near me'),
            style: OutlinedButton.styleFrom(
              foregroundColor: MatCareTheme.emergency,
              side: BorderSide(
                color: MatCareTheme.emergency.withValues(alpha: .4),
              ),
              minimumSize: const Size(0, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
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

  void _showResource(String title) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(
        'This guide is available as a starting point for your next care step. Write down questions and discuss any personal concerns with your maternity team.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close'),
        ),
      ],
    ),
  );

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
