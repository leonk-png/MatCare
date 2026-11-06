import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_record.dart';
import '../models/maternal_health_data.dart';
import '../repositories/health_records_repository.dart';
import '../services/neon_auth_service.dart';
import '../services/worker_api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/home_action_sheets.dart';



/// MatCare Health tab — Material 3 starter screen.
/// Uses local mock data so the screen works before storage/API integration.
/// Wire callbacks to your repository, notification service, PDF exporter and SOS flow.
class HealthScreen extends StatefulWidget {
  const HealthScreen({
    super.key,
    this.pregnancyWeek = 24,
    this.isOffline = false,
    this.onNavigateTab,
  });

  final int pregnancyWeek;
  final bool isOffline;

  /// Called when the screen needs to switch to another tab in the parent
  /// [MainNavigationScaffold]. Use tab indices: 0=Home, 1=Journey,
  /// 2=FindCare, 3=Health, 4=AICare.
  final ValueChanged<int>? onNavigateTab;

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> with TickerProviderStateMixin {
  // Palette sampled from the supplied MatCare screenshot.
  static Color get _background => MatCareTheme.background;
  static Color get _surface => MatCareTheme.inputSurface;
  // static const Color _surfaceAlt = Color(0xFF3A2332);
  static const Color _border = Color(0xFF604052);
  static const Color _pink = Color(0xFFE90063);
  static const Color _softPink = Color(0xFFFFB4D0);
  static const Color _muted = Color(0xFFC8B6C1);
  static const Color _green = Color(0xFF49C49A);
  static const Color _orange = Color(0xFFFFA33D);
  static const Color _danger = Color(0xFFFF5265);

  late final TabController _trackerTabs;
  List<AppointmentItem> _savedAppointments = [];
  BloodPressureReading? _latestBp;
  bool _loading = true;
  final Set<String> _takenMeds = <String>{};
  final List<String> _bagItems = <String>[
    'Clinic card / records',
    'Baby clothes and blanket',
    'Mum’s comfortable clothes',
  ];
  final Set<String> _packedBagItems = <String>{'Clinic card / records'};
  final Map<String, String> _birthPlan = <String, String>{};
  final List<String> _medicalDocuments = <String>[];
  final List<HealthRecord> _healthRecords = <HealthRecord>[];
  bool _recordsLoading = false;
  bool _recordUploadInProgress = false;
  String? _recordsError;
  bool _showDanger = false;
  int _kickCount = 0;
  static const _birthPlanStorageKey = 'matcare_health_birth_plan';
  static const _bagItemsStorageKey = 'matcare_health_bag_items';
  static const _packedItemsStorageKey = 'matcare_health_packed_items';
  static const _documentsStorageKey = 'matcare_health_documents';

  final List<String> _trackerLabels = const [
    'Wellness', 'Weight', 'Blood pressure', 'Mood', 'Symptoms'
  ];
  final List<Map<String, dynamic>> _medications = const [
    {'name': 'Iron + folic acid (IFAS)', 'dose': '1 tablet · after breakfast', 'time': 'Due now'},
    {'name': 'Prenatal supplement', 'dose': 'As prescribed', 'time': '8:00 PM'},
  ];
  // ignore: unused_field
  final List<Map<String, String>> _appointments = const [
    {'title': 'Antenatal clinic visit', 'place': 'Kenyatta National Hospital', 'date': 'Tue, 20 Oct · 9:30 AM'},
    {'title': 'Routine blood pressure check', 'place': 'Community health clinic', 'date': 'Fri, 30 Oct · 10:00 AM'},
  ];

  @override
  void initState() {
    super.initState();
    _trackerTabs = TabController(length: _trackerLabels.length, vsync: this);
    _loadHealthData();
    _loadBirthPreparation();
    if (WorkerApiClient.canUseRemoteApi) _loadMedicalRecords();
  }

  Future<void> _loadBirthPreparation() async {
    final prefs = await SharedPreferences.getInstance();
    final savedItems = prefs.getStringList(_bagItemsStorageKey);
    final savedPacked = prefs.getStringList(_packedItemsStorageKey);
    final savedPlan = prefs.getStringList(_birthPlanStorageKey) ?? const [];
    final savedDocuments = prefs.getStringList(_documentsStorageKey);
    if (!mounted) return;
    setState(() {
      if (savedItems != null) {
        _bagItems
          ..clear()
          ..addAll(savedItems);
      }
      if (savedPacked != null) {
        _packedBagItems
          ..clear()
          ..addAll(savedPacked);
      }
      _birthPlan
        ..clear()
        ..addEntries(savedPlan.map((value) {
          final separator = value.indexOf('=');
          if (separator < 0) return MapEntry(value, '');
          return MapEntry(value.substring(0, separator), value.substring(separator + 1));
        }));
      if (savedDocuments != null) {
        _medicalDocuments
          ..clear()
          ..addAll(savedDocuments);
      }
    });
  }

  Future<void> _saveBirthPreparation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_bagItemsStorageKey, _bagItems);
    await prefs.setStringList(_packedItemsStorageKey, _packedBagItems.toList());
    await prefs.setStringList(
      _birthPlanStorageKey,
      _birthPlan.entries.map((entry) => '${entry.key}=${entry.value}').toList(),
    );
    await prefs.setStringList(_documentsStorageKey, _medicalDocuments);
  }

  Future<void> _loadHealthData() async {
    try {
      final appointments = await MaternalHealthStorage.getAppointments();
      final bp = await MaternalHealthStorage.getLatestBloodPressure();
      if (mounted) {
        setState(() {
          _savedAppointments = appointments;
          _latestBp = bp;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _trackerTabs.dispose();
    super.dispose();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final latePregnancy = widget.pregnancyWeek >= 34;
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: _background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _pink,
          brightness: Theme.of(context).brightness,
          surface: _surface,
          error: _danger,
        ),
        textTheme: Theme.of(context).textTheme.apply(
          bodyColor: MatCareTheme.mainText, displayColor: MatCareTheme.mainText,
          fontFamily: 'Inter',
        ),
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader(),
                    if (widget.isOffline) ...[
                      const SizedBox(height: 14),
                      _offlineBanner(),
                    ],
                    const SizedBox(height: 22),
                    _sectionHeading('Today', 'Your health, at a glance'),
                    const SizedBox(height: 12),
                    _todayCard(),
                    const SizedBox(height: 24),
                    _sectionHeading('Quick tools', 'Small check-ins make a difference'),
                    const SizedBox(height: 12),
                    _quickTools(latePregnancy),
                    const SizedBox(height: 24),
                    _sectionHeading('Your care team', 'People supporting your pregnancy'),
                    const SizedBox(height: 12),
                    _doctorCard(),
                    const SizedBox(height: 24),
                    _sectionHeading('Health management', 'Your records, all in one place'),
                    const SizedBox(height: 12),
                    _appointmentsCard(),
                    const SizedBox(height: 12),
                    _medicationCard(),
                    const SizedBox(height: 12),
                    _trackerCard(),
                    const SizedBox(height: 12),
                    _shareCard(),
                    const SizedBox(height: 12),
                    _medicalDocumentsCard(),
                    const SizedBox(height: 24),
                    _sectionHeading('Preparation & support', 'Feel ready for what comes next'),
                    const SizedBox(height: 12),
                    _birthPrepCard(latePregnancy),
                    const SizedBox(height: 12),
                    _postpartumCard(),
                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        'MatCare guidance supports — but does not replace — care from a qualified clinician.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() => Row(
    children: [
      Container(
        width: 46, height: 46,
        decoration: BoxDecoration(shape: BoxShape.circle, color: _surface, border: Border.all(color: _pink)),
        child: const Icon(Icons.favorite_rounded, color: _softPink),
      ),
      const SizedBox(width: 12),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your health', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, fontFamily: 'Georgia')),
        SizedBox(height: 2), Text('A little care for you and your little one', style: TextStyle(color: _muted, fontSize: 12)),
      ])),
      IconButton.filledTonal(
        tooltip: 'Emergency SOS',
        style: IconButton.styleFrom(backgroundColor: const Color(0xFF4A1727), foregroundColor: _danger),
        onPressed: () => _showSosSheet(),
        icon: const Icon(Icons.sos_rounded),
      ),
    ],
  );

  Widget _sectionHeading(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontFamily: 'Georgia', fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13)),
    ],
  );

  Widget _todayCard() => _card(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(child: Text('YOUR PREGNANCY', style: TextStyle(color: _softPink, fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.bold))),
        _pill('WEEK ${widget.pregnancyWeek}', _pink),
      ]),
      const SizedBox(height: 13),
      const Text('You’re doing great.', style: TextStyle(fontFamily: 'Georgia', fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 5),
      Text('Your next antenatal visit is coming up. Take a moment to check in with yourself today.', style: TextStyle(color: _muted, fontSize: 13, height: 1.45)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _miniStat(Icons.calendar_month_rounded, 'Next appointment', '20 Oct · 9:30 AM', _softPink)),
        const SizedBox(width: 10),
        Expanded(child: _miniStat(Icons.medication_rounded, 'Medicine due', _takenMeds.length == _medications.length ? 'All checked' : '1 dose due', _orange)),
      ]),
      const SizedBox(height: 15),
      Container(height: 1, color: _border),
      const SizedBox(height: 12),
      Row(children: [
        const Icon(Icons.favorite_border_rounded, color: _softPink, size: 20),
        const SizedBox(width: 8),
        const Expanded(child: Text('How are you feeling today?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        TextButton(onPressed: _logMood, child: const Text('Check in')),
      ]),
    ]),
  );

  Widget _miniStat(IconData icon, String label, String value, Color tint) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: _background.withValues(alpha: .55), borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(icon, color: tint, size: 19), const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
        const SizedBox(height: 3), Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis),
      ])),
    ]),
  );

  Widget _quickTools(bool latePregnancy) => SizedBox(
    height: latePregnancy ? 130 : 116,
    child: ListView(scrollDirection: Axis.horizontal, children: [
      _toolTile(Icons.directions_run_rounded, 'Kick counter', 'Count movements', _softPink, _openKickCounter),
      const SizedBox(width: 10),
      _toolTile(Icons.timer_outlined, 'Contraction timer', latePregnancy ? 'Ready when you are' : 'For later in pregnancy', _orange, _openContractionTimer, prominent: latePregnancy),
      const SizedBox(width: 10),
      _toolTile(
        Icons.restaurant_rounded,
        'AI nutrition advice',
        'Ask about a Kenyan meal',
        _green,
        _openAiCare,
      ),
      if (latePregnancy) ...[
        const SizedBox(width: 10),
        _toolTile(Icons.shopping_bag_outlined, 'Hospital bag', 'Pack with confidence', _softPink, _showBagChecklist, prominent: true),
      ],
    ]),
  );

  Widget _toolTile(IconData icon, String title, String subtitle, Color tint, VoidCallback onTap, {bool prominent = false}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      width: prominent ? 164 : 148,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: prominent ? _pink : _border, width: prominent ? 1.5 : 1)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: tint, size: 24), const Spacer(),
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 3), Text(subtitle, style: const TextStyle(color: _muted, fontSize: 10), maxLines: 2, overflow: TextOverflow.ellipsis),
      ]),
    ),
  );

  Widget _doctorCard() => _card(child: Column(children: [
    Row(children: [
      CircleAvatar(radius: 25, backgroundColor: const Color(0xFF5A3048), child: const Icon(Icons.medical_services_rounded, color: _softPink, size: 25)),
      const SizedBox(width: 12),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your care team', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        SizedBox(height: 3), Text('Antenatal care · KNH', style: TextStyle(color: _muted, fontSize: 12)),
        SizedBox(height: 3), Text('Add visits below to keep your plan current.', style: TextStyle(color: _softPink, fontSize: 11)),
      ])),
      IconButton(
        onPressed: _openFindCare,
        icon: const Icon(Icons.add_circle_outline, color: _softPink),
        tooltip: 'Find a provider',
      ),
    ]),
    const SizedBox(height: 15),
    Row(children: [
      _contactButton(Icons.calendar_month_rounded, 'Visits', () => _showAppointmentForm()),
      const SizedBox(width: 7), _contactButton(Icons.search_rounded, 'Find care', () => widget.onNavigateTab != null ? widget.onNavigateTab!(2) : Navigator.of(context).pushNamed('/find-care')),
      const SizedBox(width: 7), _contactButton(Icons.sos_rounded, 'SOS', () => Navigator.of(context).pushNamed('/sos')),
    ]),
  ]));

  Widget _contactButton(IconData icon, String label, VoidCallback onTap) => Expanded(child: InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(12),
    child: Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2), decoration: BoxDecoration(color: _background.withValues(alpha: .45), borderRadius: BorderRadius.circular(12)), child: Column(children: [Icon(icon, size: 17, color: _softPink), const SizedBox(height: 5), Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600))])),
  ));

  void _openAiCare() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(4);
    } else {
      Navigator.of(context).pushNamed('/ai-care');
    }
  }

  void _openFindCare() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(2);
    } else {
      Navigator.of(context).pushNamed('/find-care');
    }
  }

  void _logMood() => HomeActionSheets.showMoodLogger(
    context: context,
    onSaved: (reading) async {
      await MaternalHealthStorage.saveMood(reading);
      if (mounted) _message('Mood saved on this device.');
    },
  );

  void _logSymptoms() => HomeActionSheets.showSymptomsLogger(
    context: context,
    onSaved: (log) async {
      await MaternalHealthStorage.saveSymptoms(log);
      if (mounted) _message('Symptoms saved on this device.');
    },
  );

  Widget _appointmentsCard() => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _cardTitle(Icons.calendar_month_rounded, 'Appointments', 'Saved on this device'),
    const SizedBox(height: 8),
    if (_savedAppointments.isEmpty)
      const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('No appointments yet. Add your next antenatal visit.', style: TextStyle(color: _muted, fontSize: 12)))
    else ..._savedAppointments.map((a) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.event_available_rounded, color: _softPink),
      title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      subtitle: Text('${DateFormat('EEE, d MMM · h:mm a').format(a.dateTime)}${a.facility.isEmpty ? '' : '\n${a.facility}'}', style: const TextStyle(color: _muted, fontSize: 11)),
      isThreeLine: a.facility.isNotEmpty,
      trailing: IconButton(tooltip: 'Edit appointment', onPressed: () => _showAppointmentForm(a), icon: const Icon(Icons.edit_outlined, color: _softPink)),
    )),
    Row(children: [
      TextButton.icon(onPressed: () => _showAppointmentForm(), icon: const Icon(Icons.add, size: 17), label: const Text('Add visit')),
      const Spacer(),
      if (_savedAppointments.isNotEmpty) TextButton(onPressed: () => _showAppointmentActions(_savedAppointments.first), child: const Text('Manage next visit')),
    ]),
  ]));

  Widget _medicationCard() => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _cardTitle(Icons.medication_outlined, 'Medication & supplements', 'Confirm new medicines with your clinician.'),
    const SizedBox(height: 8),
    ..._medications.map((med) {
      final name = med['name'] as String;
      final taken = _takenMeds.contains(name);
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero, dense: true, controlAffinity: ListTileControlAffinity.leading,
        activeColor: _pink, value: taken,
        onChanged: (value) => setState(() => value == true ? _takenMeds.add(name) : _takenMeds.remove(name)),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        subtitle: Text('${med['dose']} · ${taken ? 'Taken' : med['time']}', style: const TextStyle(color: _muted, fontSize: 11)),
      );
    }),
    Row(children: [
      TextButton.icon(onPressed: () => _message('Add or edit medication.'), icon: const Icon(Icons.add, size: 17), label: const Text('Add medicine')),
      const Spacer(), const Icon(Icons.notifications_active_outlined, size: 16, color: _softPink), const SizedBox(width: 5), const Text('Dose reminders on', style: TextStyle(color: _muted, fontSize: 10)),
    ]),
  ]));

  Widget _trackerCard() => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _cardTitle(Icons.monitor_heart_outlined, 'Health tracker', 'Log readings and notice changes over time.'),
    const SizedBox(height: 12),
    TabBar(
      controller: _trackerTabs, isScrollable: true, tabAlignment: TabAlignment.start,
      labelColor: _softPink, unselectedLabelColor: _muted, indicatorColor: _pink,
      labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
      tabs: _trackerLabels.map((label) => Tab(text: label)).toList(),
    ),
    SizedBox(height: 130, child: TabBarView(controller: _trackerTabs, children: [
      _trackerEmpty(Icons.spa_outlined, 'No wellness logs yet', 'Add how you feel, water and sleep.'),
      _trackerEmpty(Icons.monitor_weight_outlined, 'Weight not recorded', 'Log a reading to start your trend.'),
      _latestBp == null
          ? _trackerEmpty(Icons.favorite_outline, 'No BP readings yet', 'Record your blood pressure below.')
          : _trackerEmpty(Icons.favorite_outline, _latestBp!.display, 'Last recorded ${DateFormat('d MMM, h:mm a').format(_latestBp!.recordedAt)}'),
      _trackerEmpty(Icons.mood_outlined, 'Mood check-in', 'Your feelings matter. Log a mood today.'),
      _trackerEmpty(Icons.healing_outlined, 'No symptoms logged', 'Record symptoms so you can discuss them at your visit.'),
    ])),
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: [
      _outlineAction(Icons.favorite_border, 'Log BP', () => _showBpDialog()),
      _outlineAction(Icons.mood, 'Log mood', _logMood),
      _outlineAction(Icons.water_drop_outlined, 'Water', () => _message('Water intake logged.')),
      _outlineAction(Icons.bedtime_outlined, 'Sleep', _logSleep),
      _outlineAction(Icons.add_chart, 'Symptoms', _logSymptoms),
    ]),
    const SizedBox(height: 12),
    Container(height: 1, color: _border),
    SwitchListTile(
      contentPadding: EdgeInsets.zero, dense: true, value: _showDanger,
      activeThumbColor: _danger, title: const Text('Preview danger alert state', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      subtitle: const Text('Demo only — switch on to preview emergency guidance.', style: TextStyle(color: _muted, fontSize: 10)),
      onChanged: (value) => setState(() => _showDanger = value),
    ),
    if (_showDanger) _dangerAlert(),
  ]));

  Widget _trackerEmpty(IconData icon, String title, String subtitle) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Icon(icon, color: _softPink, size: 25), const SizedBox(height: 7), Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
    const SizedBox(height: 3), Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 10)),
  ]));

  Widget _dangerAlert() => Container(
    margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: const Color(0xFF4B1724), borderRadius: BorderRadius.circular(15), border: Border.all(color: _danger)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [Icon(Icons.warning_amber_rounded, color: _danger), SizedBox(width: 8), Expanded(child: Text('Urgent health concern', style: TextStyle(color: _danger, fontWeight: FontWeight.bold))) ]),
      const SizedBox(height: 7), const Text('A blood pressure reading of 140/90 or higher, severe headache, blurred vision, bleeding, reduced baby movement or sudden swelling needs urgent medical assessment.', style: TextStyle(fontSize: 11, height: 1.45)),
      const SizedBox(height: 10), Row(children: [
        Expanded(child: FilledButton(onPressed: () => Navigator.of(context).pushNamed('/sos'), child: const Text('Get urgent help'))),
        const SizedBox(width: 8), Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _danger, side: const BorderSide(color: _danger)), onPressed: _showSosSheet, icon: const Icon(Icons.sos), label: const Text('Emergency SOS'))),
      ]),
    ]),
  );

  Widget _shareCard() => _card(child: Row(children: [
    Container(width: 42, height: 42, decoration: BoxDecoration(color: _background, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.picture_as_pdf_outlined, color: _softPink)),
    const SizedBox(width: 12), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Share summary with doctor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      SizedBox(height: 4), Text('Export your logs as a PDF. You choose what to share.', style: TextStyle(color: _muted, fontSize: 11)),
    ])),
    IconButton(onPressed: () => _message('Consent screen → generate and share PDF summary.'), icon: const Icon(Icons.chevron_right, color: _softPink)),
  ]));

  Widget _medicalDocumentsCard() => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _cardTitle(Icons.folder_shared_outlined, 'Medical documents', 'Upload and organize records for your care visits.'),
    const SizedBox(height: 8),
    if (!WorkerApiClient.canUseRemoteApi)
      const Text('Cloud documents need the Worker API URL and a signed-in Neon account. Documents on this device remain available below.', style: TextStyle(color: _muted, fontSize: 11, height: 1.4))
    else if (_recordsLoading)
      const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Center(child: CircularProgressIndicator()))
    else if (_recordsError != null)
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_recordsError!, style: const TextStyle(color: _muted, fontSize: 11)),
        TextButton.icon(onPressed: _loadMedicalRecords, icon: const Icon(Icons.refresh), label: const Text('Retry')),
      ])
    else if (_healthRecords.isEmpty && _medicalDocuments.isEmpty)
      const Text('No medical records yet. Upload a PDF or image of your antenatal card, lab results, scan or prescription.', style: TextStyle(color: _muted, fontSize: 11, height: 1.4))
    else ..._healthRecords.map((record) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.cloud_done_outlined, color: _softPink),
      title: Text(record.title, style: const TextStyle(fontSize: 12)),
      subtitle: Text('${_recordCategoryLabel(record.category)} · ${record.fileName}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 10)),
      onTap: () => _showRecordDetails(record),
      trailing: PopupMenuButton<String>(
        tooltip: 'Document actions',
        onSelected: (action) { if (action == 'download') _downloadHealthRecord(record); if (action == 'delete') _deleteHealthRecord(record); },
        itemBuilder: (context) => const [PopupMenuItem(value: 'download', child: Text('Download')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
      ),
    )),
    ..._medicalDocuments.map((name) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.phone_android_rounded, color: _muted),
      title: Text(_documentDisplayName(name), style: const TextStyle(fontSize: 12)),
      subtitle: const Text('Saved on this device (not synced)', style: TextStyle(color: _muted, fontSize: 10)),
      trailing: IconButton(tooltip: 'Remove document', onPressed: () => _removeMedicalDocument(name), icon: const Icon(Icons.close, size: 18)),
    )),
    Align(alignment: Alignment.centerLeft, child: TextButton.icon(
      onPressed: _recordUploadInProgress || !WorkerApiClient.canUseRemoteApi ? null : _chooseAndUploadDocument,
      icon: const Icon(Icons.upload_file_rounded),
      label: Text(_recordUploadInProgress ? 'Uploading…' : 'Upload medical document'),
    )),
    if (_recordUploadInProgress) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
  ]));

  HealthRecordsRepository _recordsRepository() => WorkerHealthRecordsRepository(
    WorkerApiClient(
      baseUrl: const String.fromEnvironment('MATCARE_API_BASE_URL'),
      accessToken: NeonAuthService().accessToken,
    ),
  );

  Future<void> _loadMedicalRecords() async {
    if (!WorkerApiClient.canUseRemoteApi) return;
    setState(() { _recordsLoading = true; _recordsError = null; });
    try {
      final records = await _recordsRepository().list();
      if (mounted) setState(() { _healthRecords..clear()..addAll(records); _recordsLoading = false; });
    } catch (error) {
      if (mounted) setState(() { _recordsError = error.toString(); _recordsLoading = false; });
    }
  }

  Future<void> _chooseAndUploadDocument() async {
    final titleController = TextEditingController();
    var category = 'other';
    final details = await showDialog<(String, String)>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      title: const Text('Upload medical record'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: titleController, autofocus: true, maxLength: 160, decoration: const InputDecoration(labelText: 'Document title', hintText: 'e.g. 20-week ultrasound')),
        DropdownButtonFormField<String>(initialValue: category, decoration: const InputDecoration(labelText: 'Category'), items: const [
          DropdownMenuItem(value: 'antenatal_card', child: Text('Antenatal card')),
          DropdownMenuItem(value: 'lab_result', child: Text('Lab result')),
          DropdownMenuItem(value: 'scan', child: Text('Ultrasound / scan')),
          DropdownMenuItem(value: 'prescription', child: Text('Prescription')),
          DropdownMenuItem(value: 'other', child: Text('Other')),
        ], onChanged: (value) { if (value != null) setDialogState(() => category = value); }),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () { final title = titleController.text.trim(); if (title.isNotEmpty) Navigator.pop(dialogContext, (title, category)); }, child: const Text('Choose file'))],
    )));
    titleController.dispose();
    if (details == null || !mounted) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final picked = result.files.single;
      if (picked.path == null) { _message('This file could not be accessed. Please choose another file.'); return; }
      setState(() { _recordUploadInProgress = true; _recordsError = null; });
      final uploaded = await _recordsRepository().upload(filePath: picked.path!, fileName: picked.name, title: details.$1, category: details.$2);
      if (!mounted) return;
      setState(() { _healthRecords.insert(0, uploaded); _recordUploadInProgress = false; });
      _message('Medical record uploaded securely.');
    } catch (_) {
      if (mounted) { setState(() => _recordUploadInProgress = false); _message('Could not upload the document. Check your connection and try again.'); }
    }
  }

  Future<void> _downloadHealthRecord(HealthRecord record) async {
    try {
      final bytes = await _recordsRepository().download(record.id);
      final output = await FilePicker.platform.saveFile(fileName: record.fileName, bytes: bytes, dialogTitle: 'Save medical record');
      if (mounted && output != null) _message('Document downloaded.');
    } catch (_) { if (mounted) _message('Could not download this document. Please try again.'); }
  }

  Future<void> _deleteHealthRecord(HealthRecord record) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Delete medical record?'),
      content: Text('“${record.title}” will be permanently deleted from your health records.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete'))],
    ));
    if (confirmed != true) return;
    try {
      await _recordsRepository().delete(record.id);
      if (mounted) { setState(() => _healthRecords.removeWhere((item) => item.id == record.id)); _message('Medical record deleted.'); }
    } catch (_) { if (mounted) _message('Could not delete this document. Please try again.'); }
  }

  void _showRecordDetails(HealthRecord record) => showDialog<void>(context: context, builder: (context) => AlertDialog(
    title: Text(record.title),
    content: Text('Category: ${_recordCategoryLabel(record.category)}\nFile: ${record.fileName}\nType: ${record.mimeType}\nSize: ${_formatFileSize(record.fileSize)}\nUploaded: ${DateFormat.yMMMd().format(record.uploadedAt.toLocal())}'),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
  ));

  String _recordCategoryLabel(String value) => switch (value) {
    'antenatal_card' => 'Antenatal card', 'lab_result' => 'Lab result', 'scan' => 'Ultrasound / scan', 'prescription' => 'Prescription', _ => 'Other',
  };

  String _formatFileSize(int bytes) => bytes < 1024 * 1024 ? '${(bytes / 1024).ceil()} KB' : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  String _documentDisplayName(String value) {
    final separator = value.indexOf('|');
    return separator < 0 ? value : value.substring(0, separator);
  }

  Future<void> _removeMedicalDocument(String value) async {
    setState(() => _medicalDocuments.remove(value));
    final separator = value.indexOf('|');
    if (separator >= 0) {
      try {
        final file = File(value.substring(separator + 1));
        if (await file.exists()) await file.delete();
      } catch (_) {
        // Keep the document list responsive if a saved file is already missing.
      }
    }
    await _saveBirthPreparation();
  }

  Widget _birthPrepCard(bool latePregnancy) => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [const Icon(Icons.baby_changing_station_rounded, color: _softPink), const SizedBox(width: 9), const Expanded(child: Text('Birth plan & hospital bag', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14))), if (latePregnancy) _pill('START NOW', _pink)]),
    const SizedBox(height: 7), const Text('Save your preferences and prepare essentials for mum, baby and your birth companion.', style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
    const SizedBox(height: 13),
    Row(children: [const Expanded(child: Text('Hospital bag checklist', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))), Text('${_packedBagItems.length}/${_bagItems.length} packed', style: const TextStyle(color: _softPink, fontSize: 11))]),
    const SizedBox(height: 7), ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: _bagItems.isEmpty ? 0 : _packedBagItems.length / _bagItems.length, minHeight: 6, backgroundColor: _border, color: _pink)),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: OutlinedButton.icon(onPressed: _showBirthPlanEditor, icon: const Icon(Icons.edit_note_rounded, size: 18), label: Text(_birthPlan.isEmpty ? 'Create birth plan' : 'Edit birth plan'))),
      const SizedBox(width: 9),
      Expanded(child: FilledButton.icon(onPressed: _showBagChecklist, icon: const Icon(Icons.checklist_rounded, size: 18), label: const Text('View checklist'))),
    ]),
  ]));

  Future<void> _showBirthPlanEditor() async {
    final controllers = <String, TextEditingController>{
      'Birth preferences': TextEditingController(text: _birthPlan['Birth preferences'] ?? ''),
      'Birth companion': TextEditingController(text: _birthPlan['Birth companion'] ?? ''),
      'Questions for my care team': TextEditingController(text: _birthPlan['Questions for my care team'] ?? ''),
    };
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _surface,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Birth plan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Georgia')),
          const SizedBox(height: 5),
          const Text('Write down preferences to discuss with your maternity team. Plans may need to change for safety.', style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
          const SizedBox(height: 14),
          for (final entry in controllers.entries) Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(controller: entry.value, maxLines: entry.key == 'Birth preferences' ? 3 : 2, decoration: InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          ),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save birth plan'))),
        ])),
      ),
    );
    if (saved == true && mounted) {
      setState(() => _birthPlan
        ..clear()
        ..addEntries(controllers.entries.where((e) => e.value.text.trim().isNotEmpty).map((e) => MapEntry(e.key, e.value.text.trim()))));
      await _saveBirthPreparation();
      _message('Birth plan saved on this device.');
    }
    for (final controller in controllers.values) { controller.dispose(); }
  }

  Future<void> _showBagChecklist() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _surface,
      builder: (context) => StatefulBuilder(builder: (context, setSheetState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Hospital bag checklist', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, fontFamily: 'Georgia')),
            const SizedBox(height: 5),
            const Text('Add, rename, remove or mark items as packed.', style: TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 10),
            ConstrainedBox(constraints: const BoxConstraints(maxHeight: 360), child: ListView(shrinkWrap: true, children: [
              for (final item in _bagItems) ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(value: _packedBagItems.contains(item), activeColor: _pink, onChanged: (value) async { setSheetState(() => value == true ? _packedBagItems.add(item) : _packedBagItems.remove(item)); await _saveBirthPreparation(); }),
                title: Text(item, style: const TextStyle(fontSize: 13)),
                trailing: Wrap(spacing: 0, children: [
                  IconButton(tooltip: 'Rename item', onPressed: () async { final updated = await _editBagItem(item); if (updated != null && updated.isNotEmpty && mounted) { setSheetState(() { final index = _bagItems.indexOf(item); _bagItems[index] = updated; if (_packedBagItems.remove(item)) _packedBagItems.add(updated); }); await _saveBirthPreparation(); } }, icon: const Icon(Icons.edit_outlined, size: 19)),
                  IconButton(tooltip: 'Remove item', onPressed: () async { setSheetState(() { _bagItems.remove(item); _packedBagItems.remove(item); }); await _saveBirthPreparation(); }, icon: const Icon(Icons.delete_outline_rounded, size: 19)),
                ]),
              ),
            ])),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () async { final item = await _editBagItem(); if (item != null && item.isNotEmpty && mounted) { setSheetState(() => _bagItems.add(item)); await _saveBirthPreparation(); } }, icon: const Icon(Icons.add), label: const Text('Add checklist item'))),
            const SizedBox(height: 6),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () { setState(() {}); Navigator.pop(context); }, child: const Text('Done'))),
          ]),
        ),
      )),
    );
  }

  Future<String?> _editBagItem([String? existing]) async {
    final controller = TextEditingController(text: existing ?? '');
    final result = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: Text(existing == null ? 'Add checklist item' : 'Rename checklist item'),
      content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'Item name')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save'))],
    ));
    controller.dispose();
    return result;
  }

  Widget _postpartumCard() => _card(child: Row(children: [
    Container(width: 42, height: 42, decoration: BoxDecoration(color: _background, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.family_restroom_rounded, color: _green)),
    const SizedBox(width: 12), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Postpartum & newborn', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      SizedBox(height: 4), Text('Recovery, feeding and sleep logs, baby vaccinations, and emotional wellbeing support.', style: TextStyle(color: _muted, fontSize: 11, height: 1.4)),
    ])),
    IconButton(onPressed: _showPostpartumGuide, icon: const Icon(Icons.chevron_right, color: _softPink)),
  ]));

  void _showPostpartumGuide() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Postpartum & newborn'),
      content: const Text('Use this space to plan your recovery support, feeding questions, newborn vaccinations and your emotional wellbeing check-ins.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ),
  );

  Widget _offlineBanner() => Container(
    padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF253A35), borderRadius: BorderRadius.circular(14), border: Border.all(color: _green.withValues(alpha: .5))),
    child: const Row(children: [Icon(Icons.cloud_off_rounded, color: _green), SizedBox(width: 9), Expanded(child: Text('You’re offline. Logs and checklists stay on this device and can sync when you reconnect.', style: TextStyle(fontSize: 11, height: 1.4))) ]),
  );

  Widget _card({required Widget child}) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border)),
    child: child,
  );

  Widget _cardTitle(IconData icon, String title, String subtitle) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 38, height: 38, decoration: BoxDecoration(color: _background, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _softPink, size: 20)),
    const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11, height: 1.4))])),
  ]);

  Widget _pill(String label, Color color) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(30), border: Border.all(color: color.withValues(alpha: .7))), child: Text(label, style: TextStyle(color: color == _pink ? _softPink : color, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: .7)));

  Widget _outlineAction(IconData icon, String label, VoidCallback onTap) => OutlinedButton.icon(
    onPressed: onTap, icon: Icon(icon, size: 15), label: Text(label, style: const TextStyle(fontSize: 10)),
    style: OutlinedButton.styleFrom(foregroundColor: _softPink, side: const BorderSide(color: _border), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
  );

  void _showSosSheet() => showModalBottomSheet<void>(
    context: context, backgroundColor: _surface, showDragHandle: true,
    builder: (context) => Padding(padding: const EdgeInsets.fromLTRB(22, 8, 22, 28), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [Icon(Icons.sos_rounded, color: _danger, size: 28), SizedBox(width: 10), Text('Emergency help', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, fontFamily: 'Georgia'))]),
      const SizedBox(height: 9), const Text('If you may be in danger, contact your clinician or local emergency service now. MatCare can be configured to alert your trusted contacts and share your location with your consent.', style: TextStyle(color: _muted, height: 1.5)),
      const SizedBox(height: 18), SizedBox(width: double.infinity, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: _danger), onPressed: () { Navigator.pop(context); Navigator.of(this.context).pushNamed('/sos'); }, icon: const Icon(Icons.sos), label: const Text('Open Emergency SOS'))),
    ]),
  ));

  Future<void> _showAppointmentForm([AppointmentItem? existing]) async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(text: existing?.title ?? 'Antenatal visit');
    final facility = TextEditingController(text: existing?.facility ?? '');
    final provider = TextEditingController(text: existing?.provider ?? '');
    DateTime date = existing?.dateTime ?? DateTime.now().add(const Duration(days: 7));
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        backgroundColor: _surface,
        title: Text(existing == null ? 'Add appointment' : 'Edit appointment'),
        content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Visit type'), validator: (value) => value == null || value.trim().isEmpty ? 'Enter a visit type.' : null),
          TextFormField(controller: facility, decoration: const InputDecoration(labelText: 'Facility (optional)')),
          TextFormField(controller: provider, decoration: const InputDecoration(labelText: 'Clinician (optional)')),
          const SizedBox(height: 10),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('Date and time'), subtitle: Text(DateFormat('EEE, d MMM y · h:mm a').format(date)), trailing: const Icon(Icons.calendar_today_outlined), onTap: () async {
            final picked = await showDatePicker(context: context, firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 365)), initialDate: date);
            if (picked == null || !context.mounted) return;
            final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date));
            if (time != null) setDialogState(() => date = DateTime(picked.year, picked.month, picked.day, time.hour, time.minute));
          }),
        ]))),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')), FilledButton(onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          final item = AppointmentItem(id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(), title: title.text.trim(), provider: provider.text.trim(), facility: facility.text.trim(), dateTime: date);
          await MaternalHealthStorage.saveAppointment(item);
          if (dialogContext.mounted) Navigator.pop(dialogContext, true);
        }, child: const Text('Save'))],
      ),
    ));
    title.dispose(); facility.dispose(); provider.dispose();
    if (saved == true) { await _loadHealthData(); if (mounted) _message('Appointment saved on this device.'); }
  }

  Future<void> _showAppointmentActions(AppointmentItem appointment) async {
    final action = await showModalBottomSheet<String>(context: context, backgroundColor: _surface, builder: (context) => SafeArea(child: Wrap(children: [
      ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Edit or reschedule'), onTap: () => Navigator.pop(context, 'edit')),
      ListTile(leading: const Icon(Icons.cancel_outlined, color: _danger), title: const Text('Cancel appointment'), onTap: () => Navigator.pop(context, 'delete')),
    ])));
    if (action == 'edit') {
      await _showAppointmentForm(appointment);
      return;
    }
    if (action == 'delete') {
      if (!mounted) return;
      final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('Cancel this appointment?'), content: const Text('This removes the appointment from this device.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel appointment'))])) ?? false;
      if (confirmed) { await MaternalHealthStorage.deleteAppointment(appointment.id); await _loadHealthData(); if (mounted) _message('Appointment cancelled.'); }
    }
  }

  void _showBpDialog() {
    final systolic = TextEditingController();
    final diastolic = TextEditingController();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: _surface, title: const Text('Record blood pressure'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: systolic, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Systolic (top number)', hintText: 'e.g. 118')),
        TextField(controller: diastolic, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Diastolic (bottom number)', hintText: 'e.g. 76')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () async {
        final top = int.tryParse(systolic.text) ?? 0;
        final bottom = int.tryParse(diastolic.text) ?? 0;
        if (top < 50 || top > 250 || bottom < 30 || bottom > 150 || bottom >= top) {
          _message('Enter a plausible reading with a top number higher than the bottom number.');
          return;
        }
        final reading = BloodPressureReading(systolic: top, diastolic: bottom, recordedAt: DateTime.now());
        try {
          await MaternalHealthStorage.saveBloodPressure(reading);
        } catch (_) {
          if (mounted) _message('We could not save this reading. Please try again.');
          return;
        }
        if (!mounted || !dialogContext.mounted) return;
        Navigator.pop(dialogContext);
        setState(() { _latestBp = reading; _showDanger = top >= 140 || bottom >= 90; });
        if (top >= 140 || bottom >= 90) {
          _message('High blood pressure reading. Seek urgent medical assessment.');
        } else {
          _message('Reading saved locally: $top/$bottom mmHg.');
        }
      }, child: const Text('Save reading'))],
    ));
  }

  void _logSleep() => showModalBottomSheet<void>(
    context: context, backgroundColor: _surface, showDragHandle: true,
    builder: (context) => Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Log sleep', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, fontFamily: 'Georgia')),
      const SizedBox(height: 14), Wrap(spacing: 9, runSpacing: 9, children: [
        for (final mood in ['😊 Good', '🙂 Okay', '😟 Worried', '😔 Low', '😣 Overwhelmed'])
          ActionChip(label: Text(mood), backgroundColor: _background, onPressed: () { Navigator.pop(context); _message('Mood saved locally: $mood'); }),
      ]),
      const SizedBox(height: 12), const Text('Choose the closest amount of sleep from the options above.', style: TextStyle(color: _muted, fontSize: 12)),
    ])),
  );

  void _openKickCounter() => showModalBottomSheet<void>(
    context: context, backgroundColor: _surface, isScrollControlled: true, showDragHandle: true,
    builder: (context) => StatefulBuilder(builder: (context, setSheetState) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 30), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Kick counter', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Georgia')),
        const SizedBox(height: 6), const Text('Count your baby’s movements. Follow the guidance from your maternity team.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 22), Text('$_kickCount', style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w800, color: _softPink)),
        const Text('movements counted', style: TextStyle(color: _muted)), const SizedBox(height: 20),
        SizedBox(width: 150, height: 150, child: FilledButton(onPressed: () { setSheetState(() => _kickCount++); setState(() {}); }, style: FilledButton.styleFrom(shape: const CircleBorder(), backgroundColor: _pink), child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.touch_app_rounded, size: 35), SizedBox(height: 5), Text('TAP TO COUNT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))]))),
        const SizedBox(height: 15), TextButton(onPressed: () { setSheetState(() => _kickCount = 0); setState(() => _kickCount = 0); }, child: const Text('Reset session')),
        if (_kickCount >= 10) const Text('10 movements reached. Save your session and follow your clinic’s advice.', textAlign: TextAlign.center, style: TextStyle(color: _green, fontSize: 12)),
        const SizedBox(height: 5), const Text('If movements are reduced or feel different from your baby’s usual pattern, contact your maternity unit promptly — do not wait for the counter to finish.', textAlign: TextAlign.center, style: TextStyle(color: _softPink, fontSize: 11, height: 1.4)),
      ]),
    )),
  );

  void _openContractionTimer() => showModalBottomSheet<void>(
    context: context, backgroundColor: _surface, showDragHandle: true,
    builder: (context) => Padding(padding: const EdgeInsets.fromLTRB(22, 8, 22, 28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.timer_outlined, color: _softPink, size: 38), const SizedBox(height: 8),
      const Text('Contraction timer', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, fontFamily: 'Georgia')),
      const SizedBox(height: 7), const Text('This demo screen shows where contraction timing belongs. Add a stopwatch and interval history before release.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12, height: 1.5)),
      const SizedBox(height: 12), _card(child: const Column(children: [Text('00:00', style: TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: _softPink)), Text('Duration · Interval not recorded', style: TextStyle(color: _muted, fontSize: 11))])),
      const SizedBox(height: 14), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => _message('Add start/stop timer and contraction interval tracking.'), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Start contraction'))),
      const SizedBox(height: 10), const Text('Do not rely on a timer alone to decide when to seek care. Contact your maternity team if you are concerned or have warning signs.', textAlign: TextAlign.center, style: TextStyle(color: _softPink, fontSize: 11, height: 1.4)),
    ])),
  );
}
