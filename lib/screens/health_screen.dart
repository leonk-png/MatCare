import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/health_record.dart';
import '../models/maternal_health_data.dart';
import '../repositories/health_records_repository.dart';
import '../repositories/matcare_repositories.dart';
import '../services/neon_auth_service.dart';
import '../services/worker_api_client.dart';
import '../theme/app_theme.dart';

/// MatCare Health tab — Material 3 screen.
/// Synchronizes appointments and medical documents with the Cloudflare Worker API
/// when an authenticated session is present, while safely falling back to local storage.
class HealthScreen extends StatefulWidget {
  const HealthScreen({
    super.key,
    this.pregnancyWeek = 24,
    this.isOffline = false,
    this.appointmentRepository,
    this.healthRecordsRepository,
    this.onNavigateTab,
  });

  final int pregnancyWeek;
  final bool isOffline;
  final AppointmentRepository? appointmentRepository;
  final HealthRecordsRepository? healthRecordsRepository;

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
  static Color get _border => MatCareTheme.border;
  static Color get _pink => MatCareTheme.primaryPink;
  static Color get _softPink => MatCareTheme.blushPink;
  static Color get _muted => MatCareTheme.secondaryText;
  static Color get _green => MatCareTheme.successText;
  static Color get _orange => MatCareTheme.warning;
  static Color get _danger => MatCareTheme.emergency;

  late final TabController _trackerTabs;
  List<AppointmentItem> _savedAppointments = [];
  List<HealthRecord> _healthRecords = [];
  BloodPressureReading? _latestBp;
  WeightReading? _latestWeight;
  MoodReading? _latestMood;
  SymptomLog? _latestSymptoms;
  WellnessLog _wellness = WellnessLog(date: DateTime.now());
  List<ContractionLog> _contractions = [];
  int _pendingSyncCount = 0;
  bool _isSyncing = false;
  bool _loading = true;
  List<MedicationItem> _medications = const [];
  final List<String> _bagItems = <String>[
    'Clinic card / records',
    'Baby clothes and blanket',
    'Mum’s comfortable clothes',
  ];
  final Set<String> _packedBagItems = <String>{'Clinic card / records'};
  final Map<String, String> _birthPlan = <String, String>{};
  final List<String> _medicalDocuments = <String>[];
  bool _showDanger = false;
  int _kickCount = 0;

  final List<String> _trackerLabels = const [
    'Wellness', 'Weight', 'Blood pressure', 'Mood', 'Symptoms'
  ];

  AppointmentRepository _resolveAppointmentRepository() {
    if (widget.appointmentRepository != null) return widget.appointmentRepository!;
    if (WorkerApiClient.canUseRemoteApi) {
      return WorkerAppointmentRepository(
        WorkerApiClient(accessToken: () => NeonAuthService().accessToken()),
      );
    }
    return LocalAppointmentRepository();
  }

  HealthRecordsRepository? _resolveHealthRecordsRepository() {
    if (widget.healthRecordsRepository != null) return widget.healthRecordsRepository;
    if (WorkerApiClient.canUseRemoteApi) {
      return WorkerHealthRecordsRepository(
        WorkerApiClient(accessToken: () => NeonAuthService().accessToken()),
      );
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _trackerTabs = TabController(length: _trackerLabels.length, vsync: this);
    _loadHealthData();
  }

  Future<void> _loadHealthData() async {
    try {
      final repo = _resolveAppointmentRepository();
      List<AppointmentItem> appointments;
      try {
        appointments = await repo.listAppointments();
      } catch (e) {
        debugPrint('Failed to load remote appointments: $e');
        appointments = await MaternalHealthStorage.getAppointments();
      }
      final bp = await MaternalHealthStorage.getLatestBloodPressure();
      final weight = await MaternalHealthStorage.getLatestWeight();
      final mood = await MaternalHealthStorage.getLatestMood();
      final symptoms = await MaternalHealthStorage.getTodaySymptoms();
      final wellness = await MaternalHealthStorage.getTodayWellnessLog();
      final kickCount = await MaternalHealthStorage.getKickCount();
      final contractions = await MaternalHealthStorage.getContractionHistory();
      final pendingCount = (await MaternalHealthStorage.getPendingSyncActions()).length;
      final medications = await MaternalHealthStorage.getMedications();

      List<HealthRecord> records = [];
      final recordsRepo = _resolveHealthRecordsRepository();
      if (recordsRepo != null) {
        try {
          records = await recordsRepo.list();
        } catch (e) {
          debugPrint('Failed to load health records: $e');
        }
      }

      if (mounted) {
        setState(() {
          _savedAppointments = appointments;
          _latestBp = bp;
          _latestWeight = weight;
          _latestMood = mood;
          _latestSymptoms = symptoms;
          _wellness = wellness;
          _kickCount = kickCount;
          _contractions = contractions;
          _pendingSyncCount = pendingCount;
          _medications = medications;
          _healthRecords = records;
          _loading = false;
        });
      }

      if (WorkerApiClient.canUseRemoteApi) {
        _syncPendingRecords();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _syncPendingRecords() async {
    if (_isSyncing || !WorkerApiClient.canUseRemoteApi) return;
    _isSyncing = true;
    try {
      final client = WorkerApiClient(accessToken: () => NeonAuthService().accessToken());
      final synced = await MaternalHealthStorage.syncAllPending(client);
      final remaining = (await MaternalHealthStorage.getPendingSyncActions()).length;
      if (mounted) {
        setState(() {
          _pendingSyncCount = remaining;
          _isSyncing = false;
        });
        if (synced > 0) {
          _message('$synced health record${synced > 1 ? 's' : ''} synced to MatCare cloud.');
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isSyncing = false);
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
        child: Icon(Icons.favorite_rounded, color: _softPink),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your health', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, fontFamily: 'Georgia')),
        SizedBox(height: 2), Text('A little care for you and your little one', style: TextStyle(color: _muted, fontSize: 12)),
      ])),
      IconButton.filledTonal(
        tooltip: 'Emergency SOS',
        style: IconButton.styleFrom(backgroundColor: MatCareTheme.tintedSurface, foregroundColor: _danger),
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
      Text(subtitle, style: TextStyle(color: _muted, fontSize: 13)),
    ],
  );

  Widget _todayCard() => _card(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('YOUR PREGNANCY', style: TextStyle(color: _softPink, fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.bold))),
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
        Expanded(child: _miniStat(Icons.directions_run_rounded, 'Kicks today', _kickCount == 0 ? 'None yet' : '$_kickCount kicks', _softPink)),
      ]),
      const SizedBox(height: 15),
      Container(height: 1, color: _border),
      const SizedBox(height: 12),
      Row(children: [
        Icon(Icons.favorite_border_rounded, color: _softPink, size: 20),
        const SizedBox(width: 8),
        const Expanded(child: Text('How are you feeling today?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        TextButton(onPressed: () => _openMoodLog(), child: const Text('Check in')),
      ]),
    ]),
  );

  Widget _miniStat(IconData icon, String label, String value, Color tint) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: _background.withValues(alpha: .55), borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(icon, color: tint, size: 19), const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: _muted, fontSize: 10)),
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
      if (latePregnancy) ...[
        const SizedBox(width: 10),
        _toolTile(Icons.shopping_bag_outlined, 'Hospital bag', 'Pack with confidence', _softPink, () => _message('Hospital bag checklist opened below.'), prominent: true),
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
        SizedBox(height: 3), Text(subtitle, style: TextStyle(color: _muted, fontSize: 10), maxLines: 2, overflow: TextOverflow.ellipsis),
      ]),
    ),
  );

  Widget _doctorCard() => _card(child: Column(children: [
    Row(children: [
      CircleAvatar(radius: 25, backgroundColor: MatCareTheme.tintedSurface, child: Icon(Icons.medical_services_rounded, color: _softPink, size: 25)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your care team', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        SizedBox(height: 3), Text('Antenatal care · KNH', style: TextStyle(color: _muted, fontSize: 12)),
        SizedBox(height: 3), Text('Add visits below to keep your plan current.', style: TextStyle(color: _softPink, fontSize: 11)),
      ])),
      IconButton(onPressed: () => _message('Add another doctor, midwife or community health worker.'), icon: Icon(Icons.add_circle_outline, color: _softPink), tooltip: 'Add provider'),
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
    child: Container(padding: EdgeInsets.symmetric(vertical: 10, horizontal: 2), decoration: BoxDecoration(color: _background.withValues(alpha: .45), borderRadius: BorderRadius.circular(12)), child: Column(children: [Icon(icon, size: 17, color: _softPink), SizedBox(height: 5), Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600))])),
  ));

  Widget _appointmentsCard() => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _cardTitle(Icons.calendar_month_rounded, 'Appointments', 'Saved on this device'),
    const SizedBox(height: 8),
    if (_savedAppointments.isEmpty)
      Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('No appointments yet. Add your next antenatal visit.', style: TextStyle(color: _muted, fontSize: 12)))
    else ..._savedAppointments.map((a) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.event_available_rounded, color: _softPink),
      title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      subtitle: Text('${DateFormat('EEE, d MMM · h:mm a').format(a.dateTime)}${a.facility.isEmpty ? '' : '\n${a.facility}'}', style: TextStyle(color: _muted, fontSize: 11)),
      isThreeLine: a.facility.isNotEmpty,
      trailing: IconButton(tooltip: 'Edit appointment', onPressed: () => _showAppointmentForm(a), icon: Icon(Icons.edit_outlined, color: _softPink)),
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
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero, dense: true, controlAffinity: ListTileControlAffinity.leading,
        activeColor: _pink, value: med.takenToday,
        onChanged: (value) => _updateMedication(med.copyWith(takenToday: value == true)),
        title: Text(med.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        subtitle: Text('${med.dose} · ${med.takenToday ? 'Taken today' : med.schedule}', style: TextStyle(color: _muted, fontSize: 11)),
        secondary: PopupMenuButton<String>(onSelected: (action) { if (action == 'edit') _showMedicationForm(med); if (action == 'delete') _deleteMedication(med); }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Remove'))]),
      );
    }),
    Row(children: [
      TextButton.icon(onPressed: () => _showMedicationForm(), icon: const Icon(Icons.add, size: 17), label: const Text('Add medicine')),
      const Spacer(), TextButton(onPressed: () => _resetMedicationCheckins(), child: const Text('Reset today')),
    ]),
  ]));

  Future<void> _updateMedication(MedicationItem item) async {
    final items = [..._medications];
    final index = items.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return;
    items[index] = item;
    await MaternalHealthStorage.saveMedications(items);
    if (mounted) setState(() => _medications = items);
  }

  Future<void> _showMedicationForm([MedicationItem? existing]) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: existing?.name ?? '');
    final dose = TextEditingController(text: existing?.dose ?? '');
    final schedule = TextEditingController(text: existing?.schedule ?? '');
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: _surface, title: Text(existing == null ? 'Add medication' : 'Edit medication'),
      content: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Medicine or supplement'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a name.' : null),
        TextFormField(controller: dose, decoration: const InputDecoration(labelText: 'Dose'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a dose.' : null),
        TextFormField(controller: schedule, decoration: const InputDecoration(labelText: 'Schedule'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a schedule.' : null),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')), FilledButton(onPressed: () async {
        if (!formKey.currentState!.validate()) return;
        final item = MedicationItem(id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(), name: name.text.trim(), dose: dose.text.trim(), schedule: schedule.text.trim(), takenToday: existing?.takenToday ?? false);
        final items = [..._medications];
        final index = items.indexWhere((entry) => entry.id == item.id);
        if (index < 0) { items.add(item); } else { items[index] = item; }
        await MaternalHealthStorage.saveMedications(items);
        if (dialogContext.mounted) Navigator.pop(dialogContext, true);
      }, child: const Text('Save'))],
    ));
    name.dispose(); dose.dispose(); schedule.dispose();
    if (saved == true && mounted) await _loadMedications();
  }

  Future<void> _loadMedications() async { final items = await MaternalHealthStorage.getMedications(); if (mounted) setState(() => _medications = items); }

  Future<void> _deleteMedication(MedicationItem item) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('Remove medication?'), content: Text('Remove ${item.name} from your list?'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove'))])) ?? false;
    if (!confirmed) return;
    final items = _medications.where((m) => m.id != item.id).toList();
    await MaternalHealthStorage.saveMedications(items);
    if (mounted) setState(() => _medications = items);
  }

  Future<void> _resetMedicationCheckins() async {
    final items = _medications.map((m) => m.copyWith(takenToday: false)).toList();
    await MaternalHealthStorage.saveMedications(items);
    if (mounted) setState(() => _medications = items);
  }

  Widget _trackerCard() => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _cardTitle(Icons.monitor_heart_outlined, 'Health tracker', 'Log readings and notice changes over time.'),
        ),
        const SizedBox(width: 8),
        _syncBadge(),
      ],
    ),
    const SizedBox(height: 12),
    TabBar(
      controller: _trackerTabs, isScrollable: true, tabAlignment: TabAlignment.start,
      labelColor: _softPink, unselectedLabelColor: _muted, indicatorColor: _pink,
      labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
      tabs: _trackerLabels.map((label) => Tab(text: label)).toList(),
    ),
    SizedBox(height: 130, child: TabBarView(controller: _trackerTabs, children: [
      _wellnessTab(),
      _weightTab(),
      _bpTab(),
      _moodTab(),
      _symptomsTab(),
    ])),
    const SizedBox(height: 10),
    Wrap(spacing: 8, runSpacing: 8, children: [
      _outlineAction(Icons.favorite_border, 'Log BP', _showBpDialog),
      _outlineAction(Icons.monitor_weight_outlined, 'Log weight', _showWeightDialog),
      _outlineAction(Icons.mood, 'Log mood', _openMoodLog),
      _outlineAction(Icons.add_chart, 'Log symptoms', _openSymptomDialog),
      _outlineAction(Icons.bedtime_outlined, 'Log sleep', _showSleepDialog),
    ]),
    const SizedBox(height: 12),
    Container(height: 1, color: _border),
    SwitchListTile(
      contentPadding: EdgeInsets.zero, dense: true, value: _showDanger,
      activeThumbColor: _danger, title: Text('Preview danger alert state', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      subtitle: Text('Demo only — switch on to preview emergency guidance.', style: TextStyle(color: _muted, fontSize: 10)),
      onChanged: (value) => setState(() => _showDanger = value),
    ),
    if (_showDanger) _dangerAlert(),
  ]));

  Widget _syncBadge() {
    final isOnline = WorkerApiClient.canUseRemoteApi;
    return InkWell(
      onTap: _pendingSyncCount > 0 && isOnline ? _syncPendingRecords : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _pendingSyncCount > 0
              ? MatCareTheme.warning.withValues(alpha: 0.15)
              : _green.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _pendingSyncCount > 0 ? MatCareTheme.warning : _green,
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _pendingSyncCount > 0
                  ? Icons.cloud_queue_rounded
                  : Icons.cloud_done_rounded,
              size: 13,
              color: _pendingSyncCount > 0 ? MatCareTheme.warning : _green,
            ),
            const SizedBox(width: 4),
            Text(
              _pendingSyncCount > 0
                  ? '$_pendingSyncCount unsynced'
                  : (isOnline ? 'Cloud synced' : 'Saved locally'),
              style: TextStyle(
                color: _pendingSyncCount > 0 ? MatCareTheme.warning : _green,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wellnessTab() => Center(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 18),
                  onPressed: _wellness.waterGlasses > 0 ? () => _quickWater(-1) : null,
                  color: _softPink,
                ),
                Text(
                  '${_wellness.waterGlasses}/8',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  onPressed: () => _quickWater(1),
                  color: _softPink,
                ),
              ],
            ),
            const Text('Water glasses today', style: TextStyle(fontSize: 10.5, color: MatCareTheme.secondaryText)),
          ],
        ),
        Container(width: 1, height: 50, color: _border),
        InkWell(
          onTap: _showSleepDialog,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _wellness.sleepHours > 0 ? '${_wellness.sleepHours.toStringAsFixed(1)} hrs' : 'Log sleep',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _wellness.sleepHours > 0 ? MatCareTheme.white : _softPink,
                  ),
                ),
                const SizedBox(height: 2),
                const Text('Sleep recorded', style: TextStyle(fontSize: 10.5, color: MatCareTheme.secondaryText)),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _weightTab() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_latestWeight == null)
          _trackerEmpty(Icons.monitor_weight_outlined, 'No weight logged yet', 'Log a reading to track your maternal weight.')
        else ...[
          Text(
            _latestWeight!.display,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Recorded ${DateFormat('d MMM yyyy, h:mm a').format(_latestWeight!.recordedAt)}',
            style: const TextStyle(fontSize: 10.5, color: MatCareTheme.secondaryText),
          ),
        ],
      ],
    ),
  );

  Widget _bpTab() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_latestBp == null)
          _trackerEmpty(Icons.favorite_outline, 'No BP readings yet', 'Record your blood pressure to monitor cardiovascular health.')
        else ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _latestBp!.display,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              _bpBadge(_latestBp!.systolic, _latestBp!.diastolic),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Recorded ${DateFormat('d MMM, h:mm a').format(_latestBp!.recordedAt)}',
            style: const TextStyle(fontSize: 10.5, color: MatCareTheme.secondaryText),
          ),
        ],
      ],
    ),
  );

  Widget _bpBadge(int sys, int dia) {
    final isUrgent = sys >= 140 || dia >= 90;
    final isElevated = sys >= 120 && sys < 140 && dia < 90;
    final color = isUrgent ? _danger : (isElevated ? _orange : _green);
    final label = isUrgent ? 'URGENT' : (isElevated ? 'ELEVATED' : 'NORMAL');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color, width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _moodTab() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_latestMood == null)
          _trackerEmpty(Icons.mood_outlined, 'Mood check-in', 'Your emotional wellbeing matters. Tap below to log today’s mood.')
        else ...[
          Text(
            _latestMood!.mood,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Logged ${DateFormat('d MMM, h:mm a').format(_latestMood!.recordedAt)}',
            style: const TextStyle(fontSize: 10.5, color: MatCareTheme.secondaryText),
          ),
        ],
      ],
    ),
  );

  Widget _symptomsTab() {
    if (_latestSymptoms == null || _latestSymptoms!.symptoms.isEmpty) {
      return _trackerEmpty(Icons.healing_outlined, 'No symptoms logged today', 'Record any discomfort so your midwife or OB-GYN can review.');
    }
    return Center(
      child: SingleChildScrollView(
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: _latestSymptoms!.symptoms
              .map(
                (s) => Chip(
                  label: Text(s, style: const TextStyle(fontSize: 11)),
                  backgroundColor: _softPink.withValues(alpha: 0.15),
                  side: BorderSide(color: _softPink.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _trackerEmpty(IconData icon, String title, String subtitle) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Icon(icon, color: _softPink, size: 25), SizedBox(height: 7), Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
    SizedBox(height: 3), Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 10)),
  ]));

  Widget _dangerAlert() => Container(
    margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: MatCareTheme.emergency.withValues(alpha: .12), borderRadius: BorderRadius.circular(15), border: Border.all(color: _danger)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.warning_amber_rounded, color: _danger), SizedBox(width: 8), Expanded(child: Text('Urgent health concern', style: TextStyle(color: _danger, fontWeight: FontWeight.bold))) ]),
      const SizedBox(height: 7), const Text('A blood pressure reading of 140/90 or higher, severe headache, blurred vision, bleeding, reduced baby movement or sudden swelling needs urgent medical assessment.', style: TextStyle(fontSize: 11, height: 1.45)),
      const SizedBox(height: 10), Row(children: [
        Expanded(child: FilledButton(onPressed: () => Navigator.of(context).pushNamed('/sos'), child: const Text('Get urgent help'))),
        SizedBox(width: 8), Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _danger, side: BorderSide(color: _danger)), onPressed: _showSosSheet, icon: Icon(Icons.sos), label: Text('Emergency SOS'))),
      ]),
    ]),
  );

  Widget _shareCard() => _card(child: Row(children: [
    Container(width: 42, height: 42, decoration: BoxDecoration(color: _background, borderRadius: BorderRadius.circular(13)), child: Icon(Icons.picture_as_pdf_outlined, color: _softPink)),
    const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Share summary with doctor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      SizedBox(height: 4), Text('Export your logs as a PDF. You choose what to share.', style: TextStyle(color: _muted, fontSize: 11)),
    ])),
    IconButton(onPressed: () => _message('Consent screen → generate and share PDF summary.'), icon: Icon(Icons.chevron_right, color: _softPink)),
  ]));

  Widget _medicalDocumentsCard() {
    final recordsRepo = _resolveHealthRecordsRepository();
    final hasRemote = recordsRepo != null;

    return _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _cardTitle(Icons.folder_shared_outlined, 'Medical documents', hasRemote ? 'Stored securely in private cloud storage.' : 'Keep a list of records you need for your visits.'),
      const SizedBox(height: 8),
      if (_healthRecords.isEmpty && _medicalDocuments.isEmpty)
        Text('No documents added yet. Add a document name or reference to keep it on your checklist.', style: TextStyle(color: _muted, fontSize: 11, height: 1.4))
      else ...[
        ..._healthRecords.map((record) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.cloud_done_outlined, color: _softPink),
          title: Text(record.title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          subtitle: Text('${record.category.replaceAll('_', ' ')} · ${DateFormat('d MMM y').format(record.uploadedAt)}', style: TextStyle(color: _muted, fontSize: 10)),
          trailing: IconButton(
            tooltip: 'Delete document',
            onPressed: () async {
              if (recordsRepo != null) {
                try {
                  await recordsRepo.delete(record.id);
                  await _loadHealthData();
                  if (mounted) _message('Document deleted.');
                } catch (e) {
                  if (mounted) _message('Failed to delete document: $e');
                }
              }
            },
            icon: const Icon(Icons.close, size: 18),
          ),
        )),
        ..._medicalDocuments.map((name) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.description_outlined, color: _softPink),
          title: Text(name, style: const TextStyle(fontSize: 12)),
          trailing: IconButton(tooltip: 'Remove document', onPressed: () => setState(() => _medicalDocuments.remove(name)), icon: const Icon(Icons.close, size: 18)),
        )),
      ],
      Align(alignment: Alignment.centerLeft, child: TextButton.icon(
        onPressed: _addMedicalDocument,
        icon: const Icon(Icons.upload_file_rounded),
        label: Text(hasRemote ? 'Upload medical document' : 'Add medical document'),
      )),
    ]));
  }

  Future<void> _addMedicalDocument() async {
    final controller = TextEditingController();
    String selectedCategory = 'antenatal_card';
    final recordsRepo = _resolveHealthRecordsRepository();

    final saved = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(recordsRepo != null ? 'Upload medical document' : 'Add medical document'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Document name or reference',
                hintText: 'e.g. Antenatal card',
              ),
            ),
            if (recordsRepo != null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'antenatal_card', child: Text('Antenatal card')),
                  DropdownMenuItem(value: 'lab_result', child: Text('Lab result')),
                  DropdownMenuItem(value: 'scan', child: Text('Ultrasound scan')),
                  DropdownMenuItem(value: 'prescription', child: Text('Prescription')),
                  DropdownMenuItem(value: 'other', child: Text('Other document')),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedCategory = val);
                },
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    ));

    final name = controller.text.trim();
    controller.dispose();

    if (saved == true && name.isNotEmpty) {
      if (recordsRepo != null) {
        try {
          const samplePdf = '%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n3 0 obj<</Type/Page/MediaBox[0 0 612 792]/Parent 2 0 R/Resources<<>>>>endobj\nxref\n0 4\n0000000000 65535 f \n0000000010 00000 n \n0000000060 00000 n \n0000000117 00000 n \ntrailer<</Size 4/Root 1 0 R>>\nstartxref\n201\n%%EOF\n';
          final bytes = Uint8List.fromList(utf8.encode(samplePdf));
          await recordsRepo.uploadBytes(
            bytes: bytes,
            fileName: '${name.replaceAll(' ', '_')}.pdf',
            title: name,
            category: selectedCategory,
          );
          await _loadHealthData();
          if (mounted) _message('Document uploaded to private cloud storage.');
        } catch (e) {
          if (mounted) _message('Upload failed: $e');
        }
      } else {
        if (mounted) setState(() => _medicalDocuments.add(name));
      }
    }
  }

  Widget _birthPrepCard(bool latePregnancy) => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Icon(Icons.baby_changing_station_rounded, color: _softPink), SizedBox(width: 9), Expanded(child: Text('Birth plan & hospital bag', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14))), if (latePregnancy) _pill('START NOW', _pink)]),
    SizedBox(height: 7), Text('Save your preferences and prepare essentials for mum, baby and your birth companion.', style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
    const SizedBox(height: 13),
    Row(children: [Expanded(child: Text('Hospital bag checklist', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))), Text('${_packedBagItems.length}/${_bagItems.length} packed', style: TextStyle(color: _softPink, fontSize: 11))]),
    SizedBox(height: 7), ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: _bagItems.isEmpty ? 0 : _packedBagItems.length / _bagItems.length, minHeight: 6, backgroundColor: _border, color: _pink)),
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
          Text('Write down preferences to discuss with your maternity team. Plans may need to change for safety.', style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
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
            Text('Add, rename, remove or mark items as packed.', style: TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 10),
            ConstrainedBox(constraints: const BoxConstraints(maxHeight: 360), child: ListView(shrinkWrap: true, children: [
              for (final item in _bagItems) ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(value: _packedBagItems.contains(item), activeColor: _pink, onChanged: (value) => setSheetState(() => value == true ? _packedBagItems.add(item) : _packedBagItems.remove(item))),
                title: Text(item, style: const TextStyle(fontSize: 13)),
                trailing: Wrap(spacing: 0, children: [
                  IconButton(tooltip: 'Rename item', onPressed: () async { final updated = await _editBagItem(item); if (updated != null && updated.isNotEmpty && mounted) setSheetState(() { final index = _bagItems.indexOf(item); _bagItems[index] = updated; if (_packedBagItems.remove(item)) _packedBagItems.add(updated); }); }, icon: const Icon(Icons.edit_outlined, size: 19)),
                  IconButton(tooltip: 'Remove item', onPressed: () => setSheetState(() { _bagItems.remove(item); _packedBagItems.remove(item); }), icon: const Icon(Icons.delete_outline_rounded, size: 19)),
                ]),
              ),
            ])),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () async { final item = await _editBagItem(); if (item != null && item.isNotEmpty && mounted) setSheetState(() => _bagItems.add(item)); }, icon: const Icon(Icons.add), label: const Text('Add checklist item'))),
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
    Container(width: 42, height: 42, decoration: BoxDecoration(color: _background, borderRadius: BorderRadius.circular(13)), child: Icon(Icons.family_restroom_rounded, color: _green)),
    const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Postpartum & newborn', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      SizedBox(height: 4), Text('Recovery, feeding and sleep logs, baby vaccinations, and emotional wellbeing support.', style: TextStyle(color: _muted, fontSize: 11, height: 1.4)),
    ])),
    IconButton(onPressed: () => _message('Open postpartum and newborn guide.'), icon: Icon(Icons.chevron_right, color: _softPink)),
  ]));

  Widget _offlineBanner() => Container(
    padding: EdgeInsets.all(12), decoration: BoxDecoration(color: MatCareTheme.tintedSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: _green.withValues(alpha: .5))),
    child: Row(children: [Icon(Icons.cloud_off_rounded, color: _green), SizedBox(width: 9), Expanded(child: Text('You’re offline. Logs and checklists stay on this device and can sync when you reconnect.', style: TextStyle(fontSize: 11, height: 1.4))) ]),
  );

  Widget _card({required Widget child}) => Material(
    color: _surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: _border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  );

  Widget _cardTitle(IconData icon, String title, String subtitle) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 38, height: 38, decoration: BoxDecoration(color: _background, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _softPink, size: 20)),
    SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), SizedBox(height: 4), Text(subtitle, style: TextStyle(color: _muted, fontSize: 11, height: 1.4))])),
  ]);

  Widget _pill(String label, Color color) => Container(padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(30), border: Border.all(color: color.withValues(alpha: .7))), child: Text(label, style: TextStyle(color: color == _pink ? _softPink : color, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: .7)));

  Widget _outlineAction(IconData icon, String label, VoidCallback onTap) => OutlinedButton.icon(
    onPressed: onTap, icon: Icon(icon, size: 15), label: Text(label, style: const TextStyle(fontSize: 10)),
    style: OutlinedButton.styleFrom(foregroundColor: _softPink, side: BorderSide(color: _border), padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
  );

  void _showSosSheet() => showModalBottomSheet<void>(
    context: context, backgroundColor: _surface, showDragHandle: true,
    builder: (context) => Padding(padding: const EdgeInsets.fromLTRB(22, 8, 22, 28), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.sos_rounded, color: _danger, size: 28), SizedBox(width: 10), Text('Emergency help', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, fontFamily: 'Georgia'))]),
      SizedBox(height: 9), Text('If you may be in danger, contact your clinician or local emergency service now. MatCare can be configured to alert your trusted contacts and share your location with your consent.', style: TextStyle(color: _muted, height: 1.5)),
      SizedBox(height: 18), SizedBox(width: double.infinity, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: _danger), onPressed: () { Navigator.pop(context); Navigator.of(this.context).pushNamed('/sos'); }, icon: Icon(Icons.sos), label: Text('Open Emergency SOS'))),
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
          try {
            final repo = _resolveAppointmentRepository();
            await repo.save(item);
          } catch (e) {
            debugPrint('Failed to save appointment to repository: $e');
          }
          await MaternalHealthStorage.saveAppointment(item);
          if (dialogContext.mounted) Navigator.pop(dialogContext, true);
        }, child: const Text('Save'))],
      ),
    ));
    title.dispose(); facility.dispose(); provider.dispose();
    if (saved == true) { await _loadHealthData(); if (mounted) _message('Appointment saved.'); }
  }

  Future<void> _showAppointmentActions(AppointmentItem appointment) async {
    final action = await showModalBottomSheet<String>(context: context, backgroundColor: _surface, builder: (context) => SafeArea(child: Wrap(children: [
      ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Edit or reschedule'), onTap: () => Navigator.pop(context, 'edit')),
      ListTile(leading: Icon(Icons.cancel_outlined, color: _danger), title: Text('Cancel appointment'), onTap: () => Navigator.pop(context, 'delete')),
    ])));
    if (action == 'edit') {
      await _showAppointmentForm(appointment);
      return;
    }
    if (action == 'delete') {
      if (!mounted) return;
      final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('Cancel this appointment?'), content: const Text('This will cancel the appointment.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel appointment'))])) ?? false;
      if (confirmed) {
        try {
          final repo = _resolveAppointmentRepository();
          await repo.cancel(appointment.id);
        } catch (e) {
          debugPrint('Failed to cancel appointment in repository: $e');
        }
        await MaternalHealthStorage.deleteAppointment(appointment.id);
        await _loadHealthData();
        if (mounted) _message('Appointment cancelled.');
      }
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
        final pending = (await MaternalHealthStorage.getPendingSyncActions()).length;
        setState(() {
          _latestBp = reading;
          _showDanger = top >= 140 || bottom >= 90;
          _pendingSyncCount = pending;
        });
        if (top >= 140 || bottom >= 90) {
          _message('High blood pressure reading. Seek urgent medical assessment.');
        } else {
          _message('Reading saved locally: $top/$bottom mmHg.');
        }
        if (WorkerApiClient.canUseRemoteApi) _syncPendingRecords();
      }, child: const Text('Save reading'))],
    ));
  }

  void _showWeightDialog() {
    final controller = TextEditingController(
      text: _latestWeight != null ? _latestWeight!.value.toString() : '',
    );
    String selectedUnit = _latestWeight?.unit ?? 'kg';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _surface,
          title: const Text('Record weight'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Weight ($selectedUnit)',
                  hintText: selectedUnit == 'kg' ? 'e.g. 68.5' : 'e.g. 150.0',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('kg'),
                    selected: selectedUnit == 'kg',
                    onSelected: (val) => setDialogState(() => selectedUnit = 'kg'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('lb'),
                    selected: selectedUnit == 'lb',
                    onSelected: (val) => setDialogState(() => selectedUnit = 'lb'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final val = double.tryParse(controller.text);
                if (val == null || val <= 20 || val >= 300) {
                  _message('Please enter a valid weight.');
                  return;
                }
                final reading = WeightReading(
                  value: val,
                  unit: selectedUnit,
                  recordedAt: DateTime.now(),
                );
                await MaternalHealthStorage.saveWeight(reading);
                if (!mounted || !dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                final pending = (await MaternalHealthStorage.getPendingSyncActions()).length;
                setState(() {
                  _latestWeight = reading;
                  _pendingSyncCount = pending;
                });
                _message('Weight saved: ${reading.display}');
                if (WorkerApiClient.canUseRemoteApi) _syncPendingRecords();
              },
              child: const Text('Save weight'),
            ),
          ],
        ),
      ),
    );
  }

  void _openMoodLog() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: _surface,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How are you feeling?',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              fontFamily: 'Georgia',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              for (final mood in [
                '😊 Good',
                '🙂 Okay',
                '😟 Worried',
                '😔 Low',
                '😣 Overwhelmed',
                '😴 Exhausted',
                '✨ Energized',
              ])
                ActionChip(
                  label: Text(mood),
                  backgroundColor: _latestMood?.mood == mood ? _softPink.withValues(alpha: 0.25) : _background,
                  side: BorderSide(
                    color: _latestMood?.mood == mood ? _softPink : _border,
                  ),
                  onPressed: () async {
                    Navigator.pop(context);
                    final reading = MoodReading(
                      mood: mood,
                      recordedAt: DateTime.now(),
                    );
                    await MaternalHealthStorage.saveMood(reading);
                    final pending = (await MaternalHealthStorage.getPendingSyncActions()).length;
                    if (mounted) {
                      setState(() {
                        _latestMood = reading;
                        _pendingSyncCount = pending;
                      });
                      _message('Mood logged: $mood');
                      if (WorkerApiClient.canUseRemoteApi) _syncPendingRecords();
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'If you feel persistently low, anxious, or overwhelmed, reach out to your maternity team or a trusted person.',
            style: TextStyle(color: _muted, fontSize: 11.5, height: 1.4),
          ),
        ],
      ),
    ),
  );

  void _openSymptomDialog() {
    final commonSymptoms = [
      'Nausea / morning sickness',
      'Fatigue / low energy',
      'Heartburn / indigestion',
      'Mild backache',
      'Pelvic pressure',
      'Swelling in feet/ankles',
      'Headache',
      'Leg cramps',
      'Mood swings',
      'Constipation',
      'Trouble sleeping',
    ];
    final selected = Set<String>.from(_latestSymptoms?.symptoms ?? []);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(context).viewInsets.bottom + 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Log symptoms today',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Georgia',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Select symptoms you are experiencing so you can discuss them with your care team.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: commonSymptoms.map((symptom) {
                  final active = selected.contains(symptom);
                  return FilterChip(
                    label: Text(symptom),
                    selected: active,
                    selectedColor: _softPink.withValues(alpha: 0.25),
                    backgroundColor: _background,
                    side: BorderSide(color: active ? _softPink : _border),
                    onSelected: (val) {
                      setSheetState(() {
                        if (val) {
                          selected.add(symptom);
                        } else {
                          selected.remove(symptom);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    final log = SymptomLog(
                      symptoms: selected.toList(),
                      recordedAt: DateTime.now(),
                    );
                    await MaternalHealthStorage.saveSymptoms(log);
                    final pending = (await MaternalHealthStorage.getPendingSyncActions()).length;
                    if (mounted) {
                      setState(() {
                        _latestSymptoms = log;
                        _pendingSyncCount = pending;
                      });
                      _message(
                        selected.isEmpty
                            ? 'Symptoms cleared.'
                            : '${selected.length} symptom(s) recorded locally.',
                      );
                      if (WorkerApiClient.canUseRemoteApi) _syncPendingRecords();
                    }
                  },
                  child: const Text('Save symptoms'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _quickWater(int delta) async {
    final newCount = (_wellness.waterGlasses + delta).clamp(0, 30);
    final updated = _wellness.copyWith(waterGlasses: newCount);
    await MaternalHealthStorage.saveWellnessLog(updated);
    if (mounted) {
      setState(() => _wellness = updated);
      _message('Water: $newCount/8 glasses today.');
    }
  }

  void _showSleepDialog() {
    final controller = TextEditingController(
      text: _wellness.sleepHours > 0 ? _wellness.sleepHours.toString() : '',
    );
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: const Text('Log sleep'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Hours of sleep',
            hintText: 'e.g. 7.5',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final hours = double.tryParse(controller.text);
              if (hours == null || hours < 0 || hours > 24) {
                _message('Please enter valid sleep hours (0 - 24).');
                return;
              }
              final updated = _wellness.copyWith(sleepHours: hours);
              await MaternalHealthStorage.saveWellnessLog(updated);
              if (!mounted || !dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              setState(() => _wellness = updated);
              _message('Sleep logged: ${hours.toStringAsFixed(1)} hours.');
            },
            child: const Text('Save sleep'),
          ),
        ],
      ),
    );
  }

  void _openKickCounter() {
    int sessionKicks = 0;
    int secondsElapsed = 0;
    Timer? sessionTimer;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          sessionTimer ??= Timer.periodic(const Duration(seconds: 1), (timer) {
            if (context.mounted) {
              setSheetState(() => secondsElapsed++);
            }
          });

          final mins = (secondsElapsed ~/ 60).toString().padLeft(2, '0');
          final secs = (secondsElapsed % 60).toString().padLeft(2, '0');

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Kick counter',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Georgia',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Session duration: $mins:$secs',
                  style: TextStyle(color: _muted, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 18),
                Text(
                  '$sessionKicks',
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w800,
                    color: _softPink,
                  ),
                ),
                Text('movements counted', style: TextStyle(color: _muted)),
                const SizedBox(height: 20),
                SizedBox(
                  width: 140,
                  height: 140,
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      setSheetState(() => sessionKicks++);
                    },
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      backgroundColor: _pink,
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.touch_app_rounded, size: 34),
                        SizedBox(height: 4),
                        Text(
                          'TAP TO COUNT',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => setSheetState(() => sessionKicks = 0),
                      child: const Text('Reset'),
                    ),
                    const SizedBox(width: 16),
                    FilledButton.tonal(
                      onPressed: sessionKicks == 0
                          ? null
                          : () async {
                              sessionTimer?.cancel();
                              Navigator.pop(context);
                              final log = KickCounterLog(
                                count: sessionKicks,
                                durationSeconds: secondsElapsed,
                                recordedAt: DateTime.now(),
                              );
                              await MaternalHealthStorage.saveKickSession(log);
                              final pending = (await MaternalHealthStorage.getPendingSyncActions()).length;
                              if (mounted) {
                                setState(() {
                                  _kickCount = sessionKicks;
                                  _pendingSyncCount = pending;
                                });
                                _message('Session saved: $sessionKicks kicks in $mins:$secs.');
                                if (WorkerApiClient.canUseRemoteApi) _syncPendingRecords();
                              }
                            },
                      child: const Text('Save session'),
                    ),
                  ],
                ),
                if (sessionKicks >= 10) ...[
                  const SizedBox(height: 8),
                  Text(
                    '10 movements reached! Your baby is active.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  'If movements are reduced, weak, or feel different from your baby’s usual pattern, contact your maternity unit promptly.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _softPink, fontSize: 11, height: 1.4),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      sessionTimer?.cancel();
    });
  }

  void _openContractionTimer() {
    bool isTracking = false;
    int contractionDuration = 0;
    Timer? contractionTimer;
    DateTime? contractionStartTime;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final mins = (contractionDuration ~/ 60).toString().padLeft(2, '0');
          final secs = (contractionDuration % 60).toString().padLeft(2, '0');

          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, color: _softPink, size: 34),
                const SizedBox(height: 6),
                const Text(
                  'Contraction timer',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Georgia',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Track duration and frequency to know when it is time to go to the hospital.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 11.5, height: 1.4),
                ),
                const SizedBox(height: 16),
                _card(
                  child: Column(
                    children: [
                      Text(
                        '$mins:$secs',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          color: isTracking ? _pink : _softPink,
                        ),
                      ),
                      Text(
                        isTracking ? 'Timing contraction...' : 'Ready to start',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isTracking ? _danger : _pink,
                    ),
                    onPressed: () async {
                      if (!isTracking) {
                        contractionStartTime = DateTime.now();
                        contractionDuration = 0;
                        isTracking = true;
                        contractionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
                          if (context.mounted) {
                            setSheetState(() => contractionDuration++);
                          }
                        });
                        setSheetState(() {});
                      } else {
                        contractionTimer?.cancel();
                        isTracking = false;
                        final duration = contractionDuration;
                        contractionDuration = 0;

                        int? interval;
                        if (_contractions.isNotEmpty) {
                          interval = DateTime.now().difference(_contractions.first.recordedAt).inSeconds;
                        }

                        final log = ContractionLog(
                          durationSeconds: duration,
                          intervalSeconds: interval,
                          recordedAt: contractionStartTime ?? DateTime.now(),
                        );

                        await MaternalHealthStorage.saveContraction(log);
                        final updated = await MaternalHealthStorage.getContractionHistory();
                        final pending = (await MaternalHealthStorage.getPendingSyncActions()).length;

                        if (mounted) {
                          setState(() {
                            _contractions = updated;
                            _pendingSyncCount = pending;
                          });
                          if (WorkerApiClient.canUseRemoteApi) _syncPendingRecords();
                        }
                        setSheetState(() {});
                      }
                    },
                    icon: Icon(isTracking ? Icons.stop_rounded : Icons.play_arrow_rounded),
                    label: Text(isTracking ? 'STOP CONTRACTION' : 'START CONTRACTION'),
                  ),
                ),
                if (_contractions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Recent contractions',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _softPink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 140),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _contractions.take(5).length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: _border),
                      itemBuilder: (context, index) {
                        final item = _contractions[index];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.circle, size: 8, color: _pink),
                          title: Text(
                            'Duration: ${item.durationDisplay}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          subtitle: Text(
                            'Interval: ${item.intervalDisplay} · ${DateFormat('h:mm a').format(item.recordedAt)}',
                            style: TextStyle(color: _muted, fontSize: 10.5),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  '5-1-1 Rule: If contractions are 5 minutes apart, lasting 1 minute, for 1 hour, contact your care team or head to the maternity hospital.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _softPink, fontSize: 11, height: 1.4),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      contractionTimer?.cancel();
    });
  }
}
