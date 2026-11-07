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

import '../services/ai_assistant_service.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/pregnancy_timeline.dart';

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
  static Color get lavender => MatCareTheme.lavenderAccent;
  static Color get ink => MatCareTheme.mainText;
  static Color get muted => MatCareTheme.secondaryText;

  int selectedWeek = 24;
  int selectedTab = 0;

  int get currentWeek {
    if (widget.dueDate == null) return 24; // Demo fallback only.
    final today = DateUtils.dateOnly(DateTime.now());
    final due = DateUtils.dateOnly(widget.dueDate!);
    final lmp = due.subtract(const Duration(days: 280));
    return (today.difference(lmp).inDays ~/ 7 + 1).clamp(1, 45).toInt();
  }

  int get daysRemaining {
    if (widget.dueDate == null) return 112; // Demo fallback only.
    return DateUtils.dateOnly(widget.dueDate!)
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
                lavender,
                MatCareTheme.lavenderAccent,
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

  Widget _progressCard() => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: MatCareTheme.tintedSurface,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: pink.withValues(alpha: .055),
          blurRadius: 22,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: blush, shape: BoxShape.circle),
              child: Icon(Icons.favorite_rounded, color: pink, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'YOUR PREGNANCY',
                    style: TextStyle(
                      color: pink,
                      fontSize: 10,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Week $selectedWeek · $trimester',
                    style: TextStyle(
                      color: ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${(progress * 100).round()}%',
              style: TextStyle(
                color: pink,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 19),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 9,
            backgroundColor: blush,
            valueColor: AlwaysStoppedAnimation(pink),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'First trimester',
              style: TextStyle(color: muted, fontSize: 10),
            ),
            Text('Second', style: TextStyle(color: muted, fontSize: 10)),
            Text('Third', style: TextStyle(color: muted, fontSize: 10)),
          ],
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            Expanded(
              child: _stat(
                Icons.calendar_today_rounded,
                'Due date',
                widget.dueDate == null
                    ? 'Add due date'
                    : MaterialLocalizations.of(context)
                          .formatMediumDate(widget.dueDate!),
                lavender,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                Icons.hourglass_bottom_rounded,
                'Time to go',
                daysRemaining < 0 ? 'Past due date' : '$daysRemaining days',
                MatCareTheme.tintedSurface,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _stat(IconData icon, String label, String value, Color background) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: pink, size: 17),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: muted, fontSize: 10)),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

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
      duration: const Duration(milliseconds: 220),
      child: Container(
        key: ValueKey(selectedWeek),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: MatCareTheme.tintedSurface,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "YOUR BABY'S GROWTH",
                        style: TextStyle(
                          color: pink,
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Week $selectedWeek',
                        style: TextStyle(
                          color: ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Around the size of a $babySize',
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 94,
                  height: 94,
                  decoration: BoxDecoration(
                    color: MatCareTheme.blushPink,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      _fruitEmoji(babySize),
                      style: TextStyle(fontSize: 48),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              selectedWeek < 14
                  ? 'Your baby is developing rapidly. Each week brings new changes.'
                  : selectedWeek < 28
                  ? 'Your baby continues to grow as you move through this stage.'
                  : 'You are getting closer to meeting your little one. Keep attending your antenatal visits.',
              style: TextStyle(color: ink, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 7),
            Text(
              'Illustrative size comparison only. Development varies between pregnancies.',
              style: TextStyle(color: muted, fontSize: 10.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: selectedWeek > 4
                        ? () => changeWeek(selectedWeek - 1)
                        : null,
                    style: _outlineButton(),
                    child: Text('Previous'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: selectedWeek < 40
                        ? () => changeWeek(selectedWeek + 1)
                        : null,
                    style: _outlineButton(),
                    child: Text('Next'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  ButtonStyle _outlineButton() => OutlinedButton.styleFrom(
    foregroundColor: pink,
    side: BorderSide(color: pink.withValues(alpha: .25)),
    minimumSize: const Size(0, 44),
    padding: const EdgeInsets.symmetric(horizontal: 5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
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
    final colors = [pink, lavender, teal, MatCareTheme.warning];
    final backgrounds = [
      blush,
      lavender,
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
        MatCareTheme.lavenderAccent,
        lavender,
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

  String _fruitEmoji(String fruit) => switch (fruit) {
    'lime' => '🍋',
    'avocado' => '🥑',
    'banana' => '🍌',
    'corn' => '🌽',
    'papaya' => '🍈',
    'coconut' => '🥥',
    'pineapple' => '🍍',
    _ => '🎃',
  };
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
