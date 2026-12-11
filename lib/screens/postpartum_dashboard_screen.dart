import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/postpartum_data.dart';
import '../services/postpartum_storage.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import 'epds_screening_screen.dart';

/// Comprehensive Fourth Trimester / Postpartum Recovery and Newborn Tracking Dashboard.
class PostpartumDashboardScreen extends StatefulWidget {
  const PostpartumDashboardScreen({super.key});

  @override
  State<PostpartumDashboardScreen> createState() => _PostpartumDashboardScreenState();
}

class _PostpartumDashboardScreenState extends State<PostpartumDashboardScreen> {
  static const Color _subtle = Color(0xFF64748B);
  bool _isLoading = true;
  late PostpartumProfile _profile;
  List<NewbornFeedingLog> _feedings = [];
  List<NewbornDiaperLog> _diapers = [];
  List<LochiaRecoveryLog> _lochiaHistory = [];
  List<EpdsAssessment> _epdsHistory = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prof = await PostpartumStorage.getProfile();
    final f = await PostpartumStorage.getFeedingLogs();
    final d = await PostpartumStorage.getDiaperLogs();
    final l = await PostpartumStorage.getLochiaHistory();
    final e = await PostpartumStorage.getEpdsHistory();

    if (!mounted) return;
    setState(() {
      _profile = prof;
      _feedings = f;
      _diapers = d;
      _lochiaHistory = l;
      _epdsHistory = e;
      _isLoading = false;
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Modal Bottom Sheets for Logging
  // ═══════════════════════════════════════════════════════════════════════════
  void _openLogFeedingSheet() {
    String method = 'breast_both';
    int minutes = 15;
    double volume = 60;
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: MatCareTheme.surfaceColor(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isBottle = method.startsWith('bottle') || method == 'pump';
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Log Newborn Feeding', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Text('Feeding Method:', style: TextStyle(fontSize: 12, color: _subtle)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    'breast_both',
                    'breast_left',
                    'breast_right',
                    'bottle_breastmilk',
                    'bottle_formula',
                    'pump',
                  ].map((m) {
                    return ChoiceChip(
                      label: Text(switch (m) {
                        'breast_both' => 'Nursing (Both sides)',
                        'breast_left' => 'Left Breast',
                        'breast_right' => 'Right Breast',
                        'bottle_breastmilk' => 'Bottle (Pumped Milk)',
                        'bottle_formula' => 'Bottle (Formula)',
                        'pump' => 'Pumping',
                        _ => m,
                      }),
                      selected: method == m,
                      onSelected: (val) {
                        if (val) setSheetState(() => method = m);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                if (!isBottle) ...[
                  Text('Nursing Duration: $minutes minutes', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Slider(
                    value: minutes.toDouble(),
                    min: 1,
                    max: 60,
                    divisions: 59,
                    activeColor: MatCareTheme.primaryPink,
                    onChanged: (val) => setSheetState(() => minutes = val.toInt()),
                  ),
                ] else ...[
                  Text('Volume: ${volume.toInt()} mL (${(volume / 29.57).toStringAsFixed(1)} oz)', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Slider(
                    value: volume,
                    min: 10,
                    max: 240,
                    divisions: 23,
                    activeColor: MatCareTheme.primaryPink,
                    onChanged: (val) => setSheetState(() => volume = val),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional, e.g. good latch, spit up)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      final log = NewbornFeedingLog(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        recordedAt: DateTime.now(),
                        method: method,
                        durationMinutes: isBottle ? null : minutes,
                        volumeMl: isBottle ? volume : null,
                        notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                      );
                      final nav = Navigator.of(ctx);
                      await PostpartumStorage.saveFeedingLog(log);
                      nav.pop();
                      _loadData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MatCareTheme.primaryPink,
                      foregroundColor: MatCareTheme.onAccentColor(context),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Save Feeding Log'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openLogDiaperSheet() {
    String type = 'wet';
    String color = 'mustard_yellow';
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: MatCareTheme.surfaceColor(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Log Diaper Change', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Text('Diaper Contents:', style: TextStyle(fontSize: 12, color: _subtle)),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'wet', label: Text('💧 Wet')),
                    ButtonSegment(value: 'dirty', label: Text('💩 Dirty')),
                    ButtonSegment(value: 'both', label: Text('✨ Both')),
                  ],
                  selected: {type},
                  onSelectionChanged: (val) => setSheetState(() => type = val.first),
                ),
                if (type != 'wet') ...[
                  const SizedBox(height: 14),
                  const Text('Stool Color & Consistency:', style: TextStyle(fontSize: 12, color: _subtle)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      'mustard_yellow',
                      'transitional_green',
                      'meconium_black',
                      'brown',
                      'red_warning',
                    ].map((c) {
                      final isRedFlag = c == 'red_warning';
                      return ChoiceChip(
                        label: Text(switch (c) {
                          'mustard_yellow' => 'Mustard Yellow',
                          'transitional_green' => 'Transitional Green',
                          'meconium_black' => 'Meconium Black',
                          'brown' => 'Brown/Formula',
                          'red_warning' => 'Red/Blood ⚠️',
                          _ => c,
                        }),
                        selected: color == c,
                        selectedColor: isRedFlag ? Colors.red.shade100 : null,
                        onSelected: (val) {
                          if (val) setSheetState(() => color = c);
                        },
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      final log = NewbornDiaperLog(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        recordedAt: DateTime.now(),
                        type: type,
                        color: color,
                        notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                      );
                      final nav = Navigator.of(ctx);
                      await PostpartumStorage.saveDiaperLog(log);
                      nav.pop();
                      _loadData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MatCareTheme.primaryPink,
                      foregroundColor: MatCareTheme.onAccentColor(context),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Save Diaper Log'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openLogLochiaSheet() {
    String stage = 'rubra';
    String flow = 'moderate';
    bool clots = false;
    int pain = 2;
    String incision = 'healing_well';
    bool fever = false;
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: MatCareTheme.surfaceColor(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Lochia & Physical Recovery Check', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Bleeding Color / Stage:', style: TextStyle(fontSize: 12, color: _subtle)),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Rubra (Dark Red, Days 1-4)'),
                        selected: stage == 'rubra',
                        onSelected: (val) => setSheetState(() => stage = 'rubra'),
                      ),
                      ChoiceChip(
                        label: const Text('Serosa (Pink/Brown, Days 4-10)'),
                        selected: stage == 'serosa',
                        onSelected: (val) => setSheetState(() => stage = 'serosa'),
                      ),
                      ChoiceChip(
                        label: const Text('Alba (Yellow/White, Days 10-28+)'),
                        selected: stage == 'alba',
                        onSelected: (val) => setSheetState(() => stage = 'alba'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Flow Amount:', style: TextStyle(fontSize: 12, color: _subtle)),
                  Wrap(
                    spacing: 8,
                    children: ['scant', 'light', 'moderate', 'heavy'].map((f) {
                      return ChoiceChip(
                        label: Text(f == 'heavy' ? 'Heavy (Soaking pad in <1h ⚠️)' : f[0].toUpperCase() + f.substring(1)),
                        selected: flow == f,
                        selectedColor: f == 'heavy' ? Colors.red.shade100 : null,
                        onSelected: (val) => setSheetState(() => flow = f),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Passed Clots Larger than a Golf Ball?'),
                    subtitle: const Text('⚠️ Passing golf-ball sized clots requires prompt clinical attention.'),
                    value: clots,
                    activeColor: Colors.red,
                    onChanged: (val) => setSheetState(() => clots = val),
                  ),
                  const Divider(),
                  Text('Perineal / Incision Pain: $pain / 10', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Slider(
                    value: pain.toDouble(),
                    min: 0,
                    max: 10,
                    divisions: 10,
                    activeColor: pain > 6 ? Colors.red : MatCareTheme.primaryPink,
                    onChanged: (val) => setSheetState(() => pain = val.toInt()),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fever or Chills (>38°C / 100.4°F)?'),
                    value: fever,
                    activeColor: Colors.red,
                    onChanged: (val) => setSheetState(() => fever = val),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Recovery notes (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        final log = LochiaRecoveryLog(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          recordedAt: DateTime.now(),
                          stage: stage,
                          flow: flow,
                          hasLargeClots: clots,
                          painRating: pain,
                          incisionHealing: incision,
                          hasFeverOrChills: fever,
                          notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                        );
                        final nav = Navigator.of(ctx);
                        await PostpartumStorage.saveLochiaLog(log);
                        nav.pop();
                        _loadData();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MatCareTheme.primaryPink,
                        foregroundColor: MatCareTheme.onAccentColor(context),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Save Recovery Check'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openEditProfileDialog() {
    final nameCtrl = TextEditingController(text: _profile.babyName);
    DateTime birth = _profile.babyBirthDate ?? DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          return AlertDialog(
            title: const Text('Postpartum Profile Details'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: "Baby's Name", border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date of Birth'),
                  subtitle: Text(DateFormat('d MMMM yyyy').format(birth)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: birth,
                      firstDate: DateTime.now().subtract(const Duration(days: 365)),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setDlgState(() => birth = picked);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  final updated = _profile.copyWith(
                    babyName: nameCtrl.text.trim().isEmpty ? 'Baby' : nameCtrl.text.trim(),
                    babyBirthDate: birth,
                  );
                  final nav = Navigator.of(ctx);
                  await PostpartumStorage.saveProfile(updated);
                  nav.pop();
                  _loadData();
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = MatCareTheme.surfaceColor(context);
    final textColor = MatCareTheme.textColor(context);
    final mutedColor = MatCareTheme.mutedColor(context);
    final borderColor = MatCareTheme.borderColor(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Postpartum Recovery')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final days = _profile.daysPostpartum;
    final todayFeeds = _feedings.where((f) {
      final now = DateTime.now();
      return f.recordedAt.year == now.year && f.recordedAt.month == now.month && f.recordedAt.day == now.day;
    }).length;

    final todayDiapers = _diapers.where((d) {
      final now = DateTime.now();
      return d.recordedAt.year == now.year && d.recordedAt.month == now.month && d.recordedAt.day == now.day;
    }).length;

    final latestLochia = _lochiaHistory.isNotEmpty ? _lochiaHistory.first : null;
    final latestEpds = _epdsHistory.isNotEmpty ? _epdsHistory.first : null;

    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      appBar: AppBar(
        title: const Text('Fourth Trimester Hub'),
        elevation: 0,
        backgroundColor: surfaceColor,
        actions: [
          IconButton(
            tooltip: 'Edit Baby & Delivery Details',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openEditProfileDialog,
          ),
        ],
      ),
      body: ResponsiveContent(
        maxWidth: 820,
        child: ListView(
          padding: EdgeInsets.all(Responsive.pagePadding(context)),
          children: [
          // Header Hero Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [MatCareTheme.primaryPink, MatCareTheme.primaryPink.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: MatCareTheme.primaryPink.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'DAY $days POSTPARTUM',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: Colors.white70,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _profile.babyName,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Healing & Nurturing',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Prioritize your recovery, rest whenever baby rests, and remember asking for support is strength.',
                  style: TextStyle(fontSize: 12.5, color: Colors.white, height: 1.3),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Quick Action Logging Tiles
          Row(
            children: [
              _buildQuickActionTile('Log Feed', Icons.child_care_rounded, MatCareTheme.primaryPink, _openLogFeedingSheet),
              const SizedBox(width: 10),
              _buildQuickActionTile('Log Diaper', Icons.water_drop_outlined, Colors.teal, _openLogDiaperSheet),
              const SizedBox(width: 10),
              _buildQuickActionTile('Lochia Check', Icons.healing_rounded, Colors.deepOrange, _openLogLochiaSheet),
              const SizedBox(width: 10),
              _buildQuickActionTile(
                'EPDS Check',
                Icons.psychology_outlined,
                Colors.purple,
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EpdsScreeningScreen()),
                ).then((_) => _loadData()),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Today at a Glance Stats
          Row(
            children: [
              _buildStatCard(
                surfaceColor,
                borderColor,
                title: 'Today Feeds',
                value: '$todayFeeds',
                subtitle: 'sessions',
                icon: Icons.baby_changing_station,
                accentColor: MatCareTheme.primaryPink,
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                surfaceColor,
                borderColor,
                title: 'Today Diapers',
                value: '$todayDiapers',
                subtitle: 'wet & soiled',
                icon: Icons.layers_outlined,
                accentColor: Colors.teal,
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                surfaceColor,
                borderColor,
                title: 'EPDS Score',
                value: latestEpds != null ? '${latestEpds.totalScore}' : '--',
                subtitle: latestEpds != null ? (latestEpds.totalScore < 10 ? 'Low risk' : 'Check-in') : 'Take screen',
                icon: Icons.mood_outlined,
                accentColor: latestEpds != null && latestEpds.totalScore >= 10 ? Colors.amber : Colors.purple,
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Critical Postpartum Warning Signs Card
          _buildWarningSignsCard(surfaceColor, borderColor),

          const SizedBox(height: 20),

          // Recent Activity Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent Activity Today', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
              TextButton(
                onPressed: _openLogFeedingSheet,
                child: const Text('Add Entry'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_feedings.isEmpty && _diapers.isEmpty && _lochiaHistory.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  Icon(Icons.history_toggle_off_rounded, size: 40, color: mutedColor),
                  const SizedBox(height: 8),
                  Text('No logs recorded yet today', style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
                  const SizedBox(height: 4),
                  Text('Tap any quick tool above to log feeding, diapers, or bleeding healing.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: mutedColor)),
                ],
              ),
            )
          else ...[
            if (latestLochia != null)
              _buildActivityTile(
                icon: Icons.bloodtype_outlined,
                color: latestLochia.hasRedFlags ? Colors.red : Colors.deepOrange,
                title: 'Lochia Check: ${latestLochia.stage.toUpperCase()}',
                subtitle: 'Flow: ${latestLochia.flow} • Pain: ${latestLochia.painRating}/10${latestLochia.hasLargeClots ? " • Large clots ⚠️" : ""}',
                time: DateFormat('h:mm a').format(latestLochia.recordedAt),
                surface: surfaceColor,
                border: borderColor,
              ),
            ..._feedings.take(3).map((f) => _buildActivityTile(
                  icon: Icons.child_care_rounded,
                  color: MatCareTheme.primaryPink,
                  title: f.methodLabel,
                  subtitle: f.volumeMl != null
                      ? '${f.volumeMl!.toInt()} mL${f.notes != null ? " • ${f.notes}" : ""}'
                      : '${f.durationMinutes ?? 15} minutes${f.notes != null ? " • ${f.notes}" : ""}',
                  time: DateFormat('h:mm a').format(f.recordedAt),
                  surface: surfaceColor,
                  border: borderColor,
                )),
            ..._diapers.take(3).map((d) => _buildActivityTile(
                  icon: Icons.water_drop_outlined,
                  color: Colors.teal,
                  title: d.typeLabel,
                  subtitle: '${d.colorLabel}${d.notes != null ? " • ${d.notes}" : ""}',
                  time: DateFormat('h:mm a').format(d.recordedAt),
                  surface: surfaceColor,
                  border: borderColor,
                )),
          ],
        ],
        ),
      ),
    );
  }

  Widget _buildQuickActionTile(String label, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color,
                child: Icon(icon, size: 18, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(Color surface, Color border, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: _subtle)),
                Icon(icon, size: 14, color: accentColor),
              ],
            ),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: accentColor)),
            Text(subtitle, style: const TextStyle(fontSize: 10.5, color: _subtle)),
          ],
        ),
      ),
    );
  }

  Widget _buildWarningSignsCard(Color surface, Color border) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emergency_outlined, color: Colors.red.shade800, size: 20),
              const SizedBox(width: 8),
              Text(
                'Postpartum Red Flags (Seek Urgent Care)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.red.shade900),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            '• Bleeding: Soaking a maxi-pad in under 1 hour, or clots larger than a golf ball.\n'
            '• Preeclampsia: Severe headache, vision changes, or sharp upper-belly pain.\n'
            '• Infection: Fever or chills >38°C (100.4°F), or foul-smelling lochia discharge.\n'
            '• Blood Clots: Redness, swelling, or localized pain in one calf.\n'
            '• Mental Health: Thoughts of hurting yourself or baby.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF7F1D1D), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String time,
    required Color surface,
    required Color border,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                Text(subtitle, style: const TextStyle(fontSize: 11.5, color: _subtle)),
              ],
            ),
          ),
          Text(time, style: const TextStyle(fontSize: 11, color: _subtle)),
        ],
      ),
    );
  }
}
