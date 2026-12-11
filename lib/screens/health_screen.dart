import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/health_record.dart';
import '../models/maternal_health_data.dart';
import '../l10n/app_localizations.dart';
import '../repositories/health_records_repository.dart';
import '../repositories/matcare_repositories.dart';
import '../services/clerk_auth_service.dart';
import '../services/health_records_cache.dart';
import '../services/worker_api_client.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/doctor_visit_summary_sheet.dart';
import 'birth_plan_screen.dart';
import 'clinical_checklist_screen.dart';
import 'postpartum_dashboard_screen.dart';

enum _DoctorContactMethod {
  call,
  message,
  whatsApp;

  String get label => switch (this) {
    call => 'phone call',
    message => 'text message',
    whatsApp => 'WhatsApp',
  };
}

/// MatCare Health tab — Material 3 screen.
/// Synchronizes appointments and medical documents with the Cloudflare Worker API
/// when an authenticated session is present, while safely falling back to local storage.
class HealthScreen extends StatefulWidget {
  const HealthScreen({
    super.key,
    this.pregnancyWeek,
    this.isOffline = false,
    this.appointmentRepository,
    this.healthRecordsRepository,
    this.onNavigateTab,
  });

  final int? pregnancyWeek;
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

class _HealthScreenState extends State<HealthScreen>
    with TickerProviderStateMixin {
  static const int _maxBumpPhotos = 4;
  static const int _maxBumpPhotoBytes = 400 * 1024;
  // Palette sampled from the supplied MatCare screenshot.
  Color get _background => MatCareTheme.pageColor(context);
  Color get _surface => MatCareTheme.surfaceColor(context);
  // static const Color _surfaceAlt = Color(0xFF3A2332);
  Color get _border => MatCareTheme.borderColor(context);
  static Color get _pink => MatCareTheme.primaryPink;
  Color get _softPink => Theme.of(context).brightness == Brightness.light
      ? MatCareTheme.primaryDark
      : MatCareTheme.blushPink;
  Color get _muted => MatCareTheme.mutedColor(context);
  Color get _tinted => MatCareTheme.secondarySurfaceColor(context);
  static Color get _green => MatCareTheme.successText;
  static Color get _orange => MatCareTheme.warning;
  static Color get _danger => MatCareTheme.emergency;

  late final TabController _trackerTabs;
  List<AppointmentItem> _savedAppointments = [];
  DoctorContact? _doctorContact;
  List<PregnancyDiaryEntry> _diaryEntries = [];
  List<BumpPhotoEntry> _bumpPhotos = [];
  final ImagePicker _imagePicker = ImagePicker();
  List<HealthRecord> _healthRecords = [];
  String? _healthRecordsError;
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
  List<String> _medicalDocuments = <String>[];
  int _kickCount = 0;

  final List<String> _trackerLabels = const [
    'Wellness',
    'Weight',
    'Blood pressure',
    'Mood',
    'Symptoms',
  ];

  AppointmentRepository _resolveAppointmentRepository() {
    if (widget.appointmentRepository != null) {
      return widget.appointmentRepository!;
    }
    if (WorkerApiClient.canUseRemoteApi) {
      return WorkerAppointmentRepository(
        WorkerApiClient(accessToken: () => ClerkAuthService().accessToken()),
      );
    }
    return LocalAppointmentRepository();
  }

  HealthRecordsRepository? _resolveHealthRecordsRepository() {
    if (widget.healthRecordsRepository != null) {
      return widget.healthRecordsRepository;
    }
    if (WorkerApiClient.canUseRemoteApi) {
      return WorkerHealthRecordsRepository(
        WorkerApiClient(accessToken: () => ClerkAuthService().accessToken()),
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
      Future<List<AppointmentItem>> loadAppointments() async {
        try {
          final appointments = await repo.listAppointments();
          if (repo is WorkerAppointmentRepository) {
            await MaternalHealthStorage.cacheRemoteAppointments(appointments);
            return await MaternalHealthStorage.getAppointments();
          }
          return appointments;
        } catch (_) {
          debugPrint('Failed to load remote appointments.');
          return await MaternalHealthStorage.getAppointments();
        }
      }

      final localData = await Future.wait<Object?>([
        loadAppointments(),
        MaternalHealthStorage.getLatestBloodPressure(),
        MaternalHealthStorage.getLatestWeight(),
        MaternalHealthStorage.getLatestMood(),
        MaternalHealthStorage.getTodaySymptoms(),
        MaternalHealthStorage.getTodayWellnessLog(),
        MaternalHealthStorage.getKickCount(),
        MaternalHealthStorage.getContractionHistory(),
        MaternalHealthStorage.getPendingSyncActions(),
        MaternalHealthStorage.getMedications(),
        MaternalHealthStorage.getLocalDocumentReferences(),
        MaternalHealthStorage.getDoctorContact(),
        MaternalHealthStorage.getPregnancyDiaryEntries(),
        MaternalHealthStorage.getBumpPhotos(),
        HealthRecordsCache.read(),
      ]);
      final appointments = localData[0] as List<AppointmentItem>;
      final bp = localData[1] as BloodPressureReading?;
      final weight = localData[2] as WeightReading?;
      final mood = localData[3] as MoodReading?;
      final symptoms = localData[4] as SymptomLog?;
      final wellness = localData[5] as WellnessLog?;
      final kickCount = localData[6] as int;
      final contractions = localData[7] as List<ContractionLog>;
      final pendingCount = (localData[8] as List<PendingSyncAction>).length;
      final medications = localData[9] as List<MedicationItem>;
      final documentReferences = localData[10] as List<String>;
      final doctorContact = localData[11] as DoctorContact?;
      final diaryEntries = localData[12] as List<PregnancyDiaryEntry>;
      final bumpPhotos = localData[13] as List<BumpPhotoEntry>;
      final cachedRecords = localData[14] as List<HealthRecord>;

      List<HealthRecord> records = cachedRecords;
      String? recordsError;
      final recordsRepo = _resolveHealthRecordsRepository();
      if (recordsRepo != null) {
        try {
          records = await recordsRepo.list();
          await HealthRecordsCache.write(records);
        } catch (_) {
          recordsError = 'Could not load cloud medical documents. Check your connection and retry.';
          records = cachedRecords;
        }
      } else {
        records = cachedRecords;
      }

      if (mounted) {
        setState(() {
          _savedAppointments = appointments;
          _latestBp = bp;
          _latestWeight = weight;
          _latestMood = mood;
          _latestSymptoms = symptoms;
          _wellness = wellness ?? _wellness;
          _kickCount = kickCount;
          _contractions = contractions;
          _pendingSyncCount = pendingCount;
          _medications = medications;
          _medicalDocuments = documentReferences;
          _doctorContact = doctorContact;
          _diaryEntries = diaryEntries;
          _bumpPhotos = bumpPhotos;
          _healthRecords = records;
          _healthRecordsError = recordsError;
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

  Future<void> _reloadCloudDocuments() async {
    final repository = _resolveHealthRecordsRepository();
    if (repository == null) return;
    try {
      final records = await repository.list();
      await HealthRecordsCache.write(records);
      if (!mounted) return;
      setState(() {
        _healthRecords = records;
        _healthRecordsError = null;
      });
    } catch (_) {
      if (!mounted) return;
      final cachedRecords = await HealthRecordsCache.read();
      if (!mounted) return;
      setState(() {
        _healthRecords = cachedRecords;
        _healthRecordsError = 'Could not load cloud medical documents. Check your connection and retry.';
      });
    }
  }

  Future<void> _syncPendingRecords() async {
    if (_isSyncing || !WorkerApiClient.canUseRemoteApi) return;
    _isSyncing = true;
    try {
      final client = WorkerApiClient(
        accessToken: () => ClerkAuthService().accessToken(),
      );
      final synced = await MaternalHealthStorage.syncAllPending(client);
      final remaining =
          (await MaternalHealthStorage.getPendingSyncActions()).length;
      if (mounted) {
        setState(() {
          _pendingSyncCount = remaining;
          _isSyncing = false;
        });
        if (synced > 0) {
          _message(
            '$synced health record${synced > 1 ? 's' : ''} synced to MatCare cloud.',
          );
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
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _t(String english, String kiswahili) =>
      context.l10n.text(english, kiswahili);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latePregnancy = (widget.pregnancyWeek ?? 0) >= 34;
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
          bodyColor: MatCareTheme.textColor(context),
          displayColor: MatCareTheme.textColor(context),
          fontFamily: 'Inter',
        ),
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: ResponsiveContent(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          Responsive.pagePadding(context),
                          14,
                          Responsive.pagePadding(context),
                          28,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildHeader(),
                            if (widget.isOffline) ...[
                              const SizedBox(height: 14),
                              _offlineBanner(),
                            ],
                            const SizedBox(height: 20),
                            _todayCard(),
                            const SizedBox(height: 24),
                            _sectionHeading(
                              l10n.text('Quick tools', 'Zana za haraka'),
                              l10n.text(
                                'Small check-ins make a difference',
                                'Kufuatilia afya yako mara kwa mara husaidia',
                              ),
                            ),
                            const SizedBox(height: 12),
                            _quickTools(latePregnancy),
                            const SizedBox(height: 24),
                            _sectionHeading(
                              l10n.text('Your care team', 'Watoa huduma wako'),
                              l10n.text(
                                'People supporting your pregnancy',
                                'Wanaokusaidia katika safari ya ujauzito',
                              ),
                            ),
                            const SizedBox(height: 12),
                            _doctorCard(),
                            const SizedBox(height: 24),
                            _sectionHeading(
                              l10n.text(
                                'Pregnancy memories',
                                'Kumbukumbu za ujauzito',
                              ),
                              l10n.text(
                                'A private diary and bump photo gallery',
                                'Shajara ya faragha na picha za safari yako',
                              ),
                            ),
                            const SizedBox(height: 12),
                            _pregnancyDiaryCard(),
                            const SizedBox(height: 12),
                            _bumpGalleryCard(),
                            const SizedBox(height: 24),
                            _sectionHeading(
                              l10n.text(
                                'Health management',
                                'Usimamizi wa afya',
                              ),
                              l10n.text(
                                'Your records, all in one place',
                                'Rekodi zako za afya, sehemu moja',
                              ),
                            ),
                            const SizedBox(height: 12),
                            _appointmentsCard(),
                            const SizedBox(height: 12),
                            _medicationCard(),
                            const SizedBox(height: 12),
                            _trackerCard(),
                            const SizedBox(height: 12),
                            _medicalDocumentsCard(),
                            const SizedBox(height: 24),
                            _sectionHeading(
                              l10n.text(
                                'Preparation & support',
                                'Maandalizi na usaidizi',
                              ),
                              l10n.text(
                                'Feel ready for what comes next',
                                'Jiandae kwa hatua zinazofuata',
                              ),
                            ),
                            const SizedBox(height: 12),
                            _birthPrepCard(latePregnancy),
                            const SizedBox(height: 12),
                            _postpartumCard(),
                            const SizedBox(height: 20),
                            Center(
                              child: Text(
                                _t(
                                  'MatCare guidance supports — but does not replace — care from a qualified clinician.',
                                  'Mwongozo wa MatCare unaunga mkono huduma za afya, lakini hauchukui nafasi ya ushauri wa mtaalamu wa afya.',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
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
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _pink.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _t('HEALTH & WELLNESS', 'AFYA NA USTAWI'),
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _t('Your health', 'Afya yako'),
                style: const TextStyle(
                  fontSize: 26,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _t(
                  'Care for you and your little one',
                  'Utunzaji wako na wa mtoto wako',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: _muted, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Emergency SOS',
          child: OutlinedButton.icon(
            onPressed: _showSosSheet,
            style: OutlinedButton.styleFrom(
              foregroundColor: MatCareTheme.textColor(context),
              backgroundColor: _pink.withValues(alpha: .10),
              side: BorderSide(color: _pink.withValues(alpha: .85)),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              minimumSize: const Size(48, 40),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            icon: Icon(Icons.error_outline_rounded, color: _pink, size: 18),
            label: Text(
              'SOS',
              style: TextStyle(
                color: MatCareTheme.textColor(context),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _sectionHeading(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontFamily: 'Georgia',
          fontSize: 21,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: TextStyle(color: _muted, fontSize: 13)),
    ],
  );

  String get _nextAppointmentLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming = _savedAppointments.where((appointment) {
      final date = appointment.dateTime;
      return !DateTime(date.year, date.month, date.day).isBefore(today);
    }).toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    if (upcoming.isEmpty) return 'Not added';
    return DateFormat('d MMM').format(upcoming.first.dateTime);
  }

  Widget _todayCard() {
    final nextAppointment = _nextAppointmentLabel;
    final hasAppointment = nextAppointment != 'Not added';
    final hasMovement = _kickCount > 0;
    final cardBorderColor = _pink.withValues(alpha: .35);

    return Material(
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: cardBorderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _t('Today', 'Leo'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (widget.pregnancyWeek != null)
                  _pill('WEEK ${widget.pregnancyWeek}', _pink),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _pink.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cardBorderColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'How are you feeling today?',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _latestMood == null
                              ? 'Log a quick check-in'
                              : 'Latest: ${_latestMood!.mood}',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () => _openMoodLog(),
                    style: FilledButton.styleFrom(
                      backgroundColor: _pink,
                      foregroundColor: MatCareTheme.onAccentColor(context),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Check in'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _todayStatTile(
                    icon: Icons.calendar_today_outlined,
                    label: 'NEXT APPOINTMENT',
                    value: hasAppointment ? nextAppointment : '+ Add one',
                    onTap: () => _showAppointmentForm(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _todayStatTile(
                    icon: Icons.directions_run_rounded,
                    label: 'MOVEMENT',
                    value: hasMovement
                        ? '$_kickCount logged'
                        : '+ Start counting',
                    onTap: _openKickCounter,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _todayActionTile(
                    icon: Icons.description_outlined,
                    label: 'Doctor visit PDF',
                    onTap: _openDoctorSummarySheet,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _todayActionTile(
                    icon: Icons.assignment_turned_in_outlined,
                    label: 'Prenatal tests',
                    onTap: _openClinicalChecklist,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.info_outline_rounded, color: _muted, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Personal records only. MatCare doesn\'t assess your health.',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _todayStatTile({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) => Material(
    color: _background.withValues(alpha: .45),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: _border.withValues(alpha: .7)),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: _muted, size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _pink,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _todayActionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => Material(
    color: _background.withValues(alpha: .45),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _border.withValues(alpha: .7)),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: _pink),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _quickTools(bool latePregnancy) => SizedBox(
    height: latePregnancy ? 130 : 116,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        _toolTile(
          Icons.picture_as_pdf_rounded,
          'Doctor visit PDF',
          '1-page clinical summary',
          _pink,
          _openDoctorSummarySheet,
          prominent: true,
        ),
        const SizedBox(width: 10),
        _toolTile(
          Icons.fact_check_rounded,
          'Prenatal tests',
          'Trimester checklist',
          _softPink,
          _openClinicalChecklist,
        ),
        const SizedBox(width: 10),
        _toolTile(
          Icons.assignment_outlined,
          'Birth plan',
          'Preferences & PDF',
          _softPink,
          _openBirthPlan,
        ),
        const SizedBox(width: 10),
        _toolTile(
          Icons.family_restroom_rounded,
          'Fourth trimester',
          'Postpartum recovery',
          _softPink,
          _openPostpartumDashboard,
        ),
        const SizedBox(width: 10),
        _toolTile(
          Icons.directions_run_rounded,
          'Kick counter',
          'Count movements',
          _softPink,
          _openKickCounter,
        ),
        const SizedBox(width: 10),
        _toolTile(
          Icons.timer_outlined,
          'Contraction timer',
          latePregnancy ? 'Ready when you are' : 'For later in pregnancy',
          _orange,
          _openContractionTimer,
          prominent: latePregnancy,
        ),
        const SizedBox(width: 10),
        if (latePregnancy) ...[
          const SizedBox(width: 10),
          _toolTile(
            Icons.shopping_bag_outlined,
            'Hospital bag',
            'Pack with confidence',
            _softPink,
            _showBagChecklist,
            prominent: true,
          ),
        ],
      ],
    ),
  );

  Widget _toolTile(
    IconData icon,
    String title,
    String subtitle,
    Color tint,
    VoidCallback onTap, {
    bool prominent = false,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      width: prominent ? 164 : 148,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: prominent ? _pink : _border,
          width: prominent ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tint, size: 24),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(color: _muted, fontSize: 10),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );

  Widget _doctorCard() => _card(
    child: Column(
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: _tinted,
              child: Icon(
                Icons.medical_services_rounded,
                color: _softPink,
                size: 25,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _doctorContact == null
                        ? _t('Your doctor', 'Daktari wako')
                        : _doctorContact!.name,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  SizedBox(height: 3),
                  Text(
                    _doctorContact?.phone ??
                        _t(
                          'No doctor contact saved yet.',
                          'Bado hujahifadhi namba ya daktari.',
                        ),
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                  SizedBox(height: 3),
                  Text(
                    _doctorContact == null
                        ? _t(
                            'Save a number to call, text, or WhatsApp your doctor.',
                            'Hifadhi nambari ili kumpigia, kumtumia SMS au WhatsApp daktari wako.',
                          )
                        : _t(
                            'Contact your doctor directly from MatCare.',
                            'Wasiliana na daktari wako moja kwa moja kupitia MatCare.',
                          ),
                    style: TextStyle(color: _softPink, fontSize: 11),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: _doctorContact == null
                  ? _t('Add doctor contact', 'Ongeza mawasiliano ya daktari')
                  : _t('Edit doctor contact', 'Hariri mawasiliano ya daktari'),
              onPressed: _editDoctorContact,
              icon: Icon(
                _doctorContact == null
                    ? Icons.person_add_alt_1_rounded
                    : Icons.edit_outlined,
                color: _softPink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (_doctorContact case final contact?) ...[
          Row(
            children: [
              _contactButton(
                Icons.call_rounded,
                _t('Call', 'Piga simu'),
                () => _contactDoctor(contact, _DoctorContactMethod.call),
              ),
              const SizedBox(width: 7),
              _contactButton(
                Icons.sms_outlined,
                _t('Message', 'Tuma SMS'),
                () => _contactDoctor(contact, _DoctorContactMethod.message),
              ),
              const SizedBox(width: 7),
              _contactButton(
                Icons.chat_rounded,
                'WhatsApp',
                () => _contactDoctor(contact, _DoctorContactMethod.whatsApp),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ] else
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _editDoctorContact,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                _t('Add doctor contact', 'Ongeza mawasiliano ya daktari'),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            _contactButton(
              Icons.calendar_month_rounded,
              _t('Visits', 'Miadi'),
              () => _showAppointmentForm(),
            ),
            const SizedBox(width: 7),
            _contactButton(
              Icons.search_rounded,
              _t('Find care', 'Tafuta huduma'),
              () => widget.onNavigateTab != null
                  ? widget.onNavigateTab!(2)
                  : Navigator.of(context).pushNamed('/find-care'),
            ),
            const SizedBox(width: 7),
            _contactButton(
              Icons.sos_rounded,
              'SOS',
              () => Navigator.of(context).pushNamed('/sos'),
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _editDoctorContact() async {
    final nameController = TextEditingController(
      text: _doctorContact?.name ?? '',
    );
    final phoneController = TextEditingController(
      text: _doctorContact?.phone ?? '',
    );
    final formKey = GlobalKey<FormState>();
    final contact = await showDialog<DoctorContact>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('Doctor contact', 'Mawasiliano ya daktari')),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: _t(
                    'Doctor or clinic name',
                    'Jina la daktari au kliniki',
                  ),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? _t('Enter a name.', 'Weka jina.')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: _t('Phone number', 'Nambari ya simu'),
                  hintText: '+254 7xx xxx xxx',
                  helperText: _t(
                    'Use the country code for WhatsApp.',
                    'Weka msimbo wa nchi kwa WhatsApp.',
                  ),
                ),
                validator: (value) {
                  final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                  return digits.length < 7
                      ? _t(
                          'Enter a valid phone number.',
                          'Weka nambari sahihi ya simu.',
                        )
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_t('Cancel', 'Ghairi')),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(
                dialogContext,
                DoctorContact(
                  name: nameController.text.trim(),
                  phone: phoneController.text.trim(),
                ),
              );
            },
            child: Text(_t('Save', 'Hifadhi')),
          ),
        ],
      ),
    );
    nameController.dispose();
    phoneController.dispose();
    if (contact == null) return;
    try {
      await MaternalHealthStorage.saveDoctorContact(contact);
      if (mounted) setState(() => _doctorContact = contact);
    } catch (_) {
      if (mounted) {
        _message(
          _t(
            'Could not save the doctor contact. Try again.',
            'Imeshindikana kuhifadhi mawasiliano ya daktari. Jaribu tena.',
          ),
        );
      }
    }
  }

  Future<void> _contactDoctor(
    DoctorContact contact,
    _DoctorContactMethod method,
  ) async {
    final number = contact.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final digits = number.replaceAll(RegExp(r'\D'), '');
    final uri = switch (method) {
      _DoctorContactMethod.call => Uri(scheme: 'tel', path: number),
      _DoctorContactMethod.message => Uri(scheme: 'sms', path: number),
      _DoctorContactMethod.whatsApp => Uri.https('wa.me', '/$digits'),
    };
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          mounted) {
        _message(
          'Could not open ${method.label}. Check that it is available on this device.',
        );
      }
    } catch (_) {
      if (mounted) _message('Could not open ${method.label}. Try again.');
    }
  }

  Widget _pregnancyDiaryCard() => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardTitle(
          Icons.menu_book_rounded,
          _t('Pregnancy diary', 'Shajara ya ujauzito'),
          _t(
            'A private space for your thoughts',
            'Mahali pa faragha pa kuandika mawazo yako',
          ),
        ),
        const SizedBox(height: 10),
        if (_diaryEntries.isEmpty)
          Text(
            _t(
              'Save a note about how you are feeling, a moment you want to remember, or a question for your next visit.',
              'Andika jinsi unavyojisikia, jambo unalotaka kukumbuka, au swali la kuuliza kwenye miadi ijayo.',
            ),
            style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
          )
        else
          ..._diaryEntries.take(3).map(_diaryEntryTile),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: () => _editDiaryEntry(),
            icon: const Icon(Icons.edit_note_rounded),
            label: Text(_t('Write in diary', 'Andika kwenye shajara')),
          ),
        ),
      ],
    ),
  );

  Widget _diaryEntryTile(PregnancyDiaryEntry entry) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _background.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                DateFormat('d MMM yyyy · h:mm a').format(entry.createdAt),
                style: TextStyle(color: _softPink, fontSize: 11),
              ),
            ),
            IconButton(
              tooltip: _t('Edit diary entry', 'Hariri maandishi ya shajara'),
              visualDensity: VisualDensity.compact,
              onPressed: () => _editDiaryEntry(entry),
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
            IconButton(
              tooltip: _t('Delete diary entry', 'Futa maandishi ya shajara'),
              visualDensity: VisualDensity.compact,
              onPressed: () => _deleteDiaryEntry(entry),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
            ),
          ],
        ),
        Text(
          entry.text,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: MatCareTheme.textColor(context), height: 1.4),
        ),
      ],
    ),
  );

  Future<void> _editDiaryEntry([PregnancyDiaryEntry? existing]) async {
    final controller = TextEditingController(text: existing?.text ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          existing == null
              ? _t('Write in your diary', 'Andika kwenye shajara yako')
              : _t('Edit entry', 'Hariri maandishi'),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SizedBox(
            width: double.maxFinite,
            child: TextField(
              controller: controller,
              autofocus: true,
              minLines: 5,
              maxLines: 9,
              maxLength: 4000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: _t(
                  'What would you like to remember today?',
                  'Ungependa kukumbuka nini kuhusu leo?',
                ),
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_t('Cancel', 'Ghairi')),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(dialogContext, controller.text.trim());
            },
            child: Text(_t('Save entry', 'Hifadhi maandishi')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text == null || text.isEmpty) return;
    final entry = PregnancyDiaryEntry(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      text: text,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    try {
      await MaternalHealthStorage.savePregnancyDiaryEntry(entry);
      final entries = await MaternalHealthStorage.getPregnancyDiaryEntries();
      if (mounted) setState(() => _diaryEntries = entries);
    } catch (_) {
      if (mounted) {
        _message(
          _t(
            'Could not save your diary entry. Try again.',
            'Imeshindikana kuhifadhi maandishi. Jaribu tena.',
          ),
        );
      }
    }
  }

  Future<void> _deleteDiaryEntry(PregnancyDiaryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          _t('Delete this diary entry?', 'Ufute maandishi haya ya shajara?'),
        ),
        content: Text(
          _t(
            'This entry will be removed from this device.',
            'Maandishi haya yatafutwa kwenye kifaa hiki.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_t('Cancel', 'Ghairi')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_t('Delete', 'Futa')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await MaternalHealthStorage.deletePregnancyDiaryEntry(entry.id);
    final entries = await MaternalHealthStorage.getPregnancyDiaryEntries();
    if (mounted) setState(() => _diaryEntries = entries);
  }

  Widget _bumpGalleryCard() => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardTitle(
          Icons.photo_library_outlined,
          _t('Bump gallery', 'Picha za safari ya ujauzito'),
          _t(
            'Milestones saved privately on this device',
            'Kumbukumbu zako za faragha, kwenye kifaa hiki',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _t(
            'Up to $_maxBumpPhotos compressed photos. MatCare does not upload them.',
            'Unaweza kuhifadhi hadi picha $_maxBumpPhotos. MatCare haizipakii mtandaoni.',
          ),
          style: TextStyle(color: _muted, fontSize: 11),
        ),
        const SizedBox(height: 12),
        if (_bumpPhotos.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
            decoration: BoxDecoration(
              color: _background.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                Icon(Icons.photo_camera_back_outlined, color: _muted, size: 30),
                const SizedBox(height: 7),
                Text(
                  _t(
                    'Your bump memories will appear here.',
                    'Picha zako za safari ya ujauzito zitaonekana hapa.',
                  ),
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _bumpPhotos.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, index) => _bumpPhotoTile(_bumpPhotos[index]),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _bumpPhotos.length >= _maxBumpPhotos
                  ? null
                  : () => _addBumpPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(_t('Choose photo', 'Chagua picha')),
            ),
            FilledButton.tonalIcon(
              onPressed: _bumpPhotos.length >= _maxBumpPhotos
                  ? null
                  : () => _addBumpPhoto(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(_t('Take photo', 'Piga picha')),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _bumpPhotoTile(BumpPhotoEntry photo) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.memory(
          base64Decode(photo.imageBase64),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => ColoredBox(
            color: _tinted,
            child: Icon(Icons.broken_image_outlined, color: _muted),
          ),
        ),
        Positioned(
          top: 6,
          right: 6,
          child: IconButton.filledTonal(
            tooltip: _t('Delete bump photo', 'Futa picha'),
            onPressed: () => _deleteBumpPhoto(photo),
            style: IconButton.styleFrom(
              backgroundColor: _background.withValues(alpha: 0.9),
              foregroundColor: MatCareTheme.textColor(context),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            color: _background.withValues(alpha: 0.82),
            child: Text(
              DateFormat('d MMM yyyy').format(photo.createdAt),
              style: TextStyle(
                color: MatCareTheme.textColor(context),
                fontSize: 11,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _addBumpPhoto(ImageSource source) async {
    if (_bumpPhotos.length >= _maxBumpPhotos) {
      _message(
        _t(
          'Delete a photo before adding another.',
          'Futa picha moja kabla ya kuongeza nyingine.',
        ),
      );
      return;
    }
    try {
      final selected = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 70,
      );
      if (selected == null) return;
      final bytes = await selected.readAsBytes();
      if (bytes.length > _maxBumpPhotoBytes) {
        if (mounted) {
          _message(
            _t(
              'This photo is too large. Choose a smaller image.',
              'Picha hii ni kubwa mno. Chagua picha ndogo zaidi.',
            ),
          );
        }
        return;
      }
      final photo = BumpPhotoEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        imageBase64: base64Encode(bytes),
        caption: '',
        createdAt: DateTime.now(),
      );
      await MaternalHealthStorage.saveBumpPhoto(photo);
      final photos = await MaternalHealthStorage.getBumpPhotos();
      if (mounted) setState(() => _bumpPhotos = photos);
    } catch (_) {
      if (mounted) {
        _message(
          _t(
            'Could not add this photo. Check the app photo permissions and try again.',
            'Imeshindikana kuongeza picha. Kagua ruhusa za picha kisha ujaribu tena.',
          ),
        );
      }
    }
  }

  Future<void> _deleteBumpPhoto(BumpPhotoEntry photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('Delete this bump photo?', 'Ufute picha hii?')),
        content: Text(
          _t(
            'This photo will be removed from this device.',
            'Picha hii itaondolewa kwenye kifaa hiki.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_t('Cancel', 'Ghairi')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_t('Delete', 'Futa')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await MaternalHealthStorage.deleteBumpPhoto(photo.id);
    final photos = await MaternalHealthStorage.getBumpPhotos();
    if (mounted) setState(() => _bumpPhotos = photos);
  }

  Widget _contactButton(IconData icon, String label, VoidCallback onTap) =>
      Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 2),
            decoration: BoxDecoration(
              color: _background.withValues(alpha: .45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(icon, size: 17, color: _softPink),
                SizedBox(height: 5),
                Text(
                  label,
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _appointmentsCard() => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardTitle(
          Icons.calendar_month_rounded,
          'Appointments',
          'Saved on this device',
        ),
        const SizedBox(height: 8),
        if (_savedAppointments.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'No appointments yet. Add your next antenatal visit.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          )
        else
          ..._savedAppointments.map(
            (a) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.event_available_rounded, color: _softPink),
              title: Text(
                a.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                '${DateFormat('EEE, d MMM · h:mm a').format(a.dateTime)}${a.facility.isEmpty ? '' : '\n${a.facility}'}',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
              isThreeLine: a.facility.isNotEmpty,
              trailing: IconButton(
                tooltip: 'Edit appointment',
                onPressed: () => _showAppointmentForm(a),
                icon: Icon(Icons.edit_outlined, color: _softPink),
              ),
            ),
          ),
        Row(
          children: [
            TextButton.icon(
              onPressed: () => _showAppointmentForm(),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Add visit'),
            ),
            const Spacer(),
            if (_savedAppointments.isNotEmpty)
              TextButton(
                onPressed: () {
                  final now = DateTime.now();
                  final upcoming =
                      _savedAppointments
                          .where((a) => !a.dateTime.isBefore(now))
                          .toList()
                        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
                  final nextVisit = upcoming.isNotEmpty
                      ? upcoming.first
                      : _savedAppointments.first;
                  _showAppointmentActions(nextVisit);
                },
                child: const Text('Manage next visit'),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _medicationCard() => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardTitle(
          Icons.medication_outlined,
          'Medication & supplements',
          'Confirm new medicines with your clinician.',
        ),
        const SizedBox(height: 8),
        if (_medications.isEmpty)
          Text(
            'No medicines saved. Add only medicines prescribed or recommended for you; MatCare does not recommend medicines.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
        ..._medications.map((med) {
          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: _pink,
            value: med.takenToday,
            onChanged: (value) =>
                _updateMedication(med.copyWith(takenToday: value == true)),
            title: Text(
              med.name,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            subtitle: Text(
              '${med.dose} · ${med.takenToday ? 'Taken today' : med.schedule}',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
            secondary: PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') _showMedicationForm(med);
                if (action == 'delete') _deleteMedication(med);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Remove')),
              ],
            ),
          );
        }),
        Row(
          children: [
            TextButton.icon(
              onPressed: () => _showMedicationForm(),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Add medicine'),
            ),
            if (_medications.isNotEmpty) ...[
              const Spacer(),
              TextButton(
                onPressed: () => _resetMedicationCheckins(),
                child: const Text('Reset today'),
              ),
            ],
          ],
        ),
      ],
    ),
  );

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
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: Text(existing == null ? 'Add medication' : 'Edit medication'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Medicine or supplement',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a name.' : null,
              ),
              TextFormField(
                controller: dose,
                decoration: const InputDecoration(labelText: 'Dose'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a dose.' : null,
              ),
              TextFormField(
                controller: schedule,
                decoration: const InputDecoration(labelText: 'Schedule'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a schedule.' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final item = MedicationItem(
                id:
                    existing?.id ??
                    DateTime.now().microsecondsSinceEpoch.toString(),
                name: name.text.trim(),
                dose: dose.text.trim(),
                schedule: schedule.text.trim(),
                takenToday: existing?.takenToday ?? false,
              );
              final items = [..._medications];
              final index = items.indexWhere((entry) => entry.id == item.id);
              if (index < 0) {
                items.add(item);
              } else {
                items[index] = item;
              }
              await MaternalHealthStorage.saveMedications(items);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    name.dispose();
    dose.dispose();
    schedule.dispose();
    if (saved == true && mounted) await _loadMedications();
  }

  Future<void> _loadMedications() async {
    final items = await MaternalHealthStorage.getMedications();
    if (mounted) setState(() => _medications = items);
  }

  Future<void> _deleteMedication(MedicationItem item) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Remove medication?'),
            content: Text('Remove ${item.name} from your list?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    final items = _medications.where((m) => m.id != item.id).toList();
    await MaternalHealthStorage.saveMedications(items);
    if (mounted) setState(() => _medications = items);
  }

  Future<void> _resetMedicationCheckins() async {
    final items = _medications
        .map((m) => m.copyWith(takenToday: false))
        .toList();
    await MaternalHealthStorage.saveMedications(items);
    if (mounted) setState(() => _medications = items);
  }

  Widget _trackerCard() => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _cardTitle(
                Icons.monitor_heart_outlined,
                'Health tracker',
                'Log readings and notice changes over time.',
              ),
            ),
            const SizedBox(width: 8),
            _syncBadge(),
          ],
        ),
        const SizedBox(height: 12),
        TabBar(
          controller: _trackerTabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: _softPink,
          unselectedLabelColor: _muted,
          indicatorColor: _pink,
          labelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
          tabs: _trackerLabels.map((label) => Tab(text: label)).toList(),
        ),
        SizedBox(
          height: 130,
          child: TabBarView(
            controller: _trackerTabs,
            children: [
              _wellnessTab(),
              _weightTab(),
              _bpTab(),
              _moodTab(),
              _symptomsTab(),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _outlineAction(Icons.favorite_border, 'Log BP', _showBpDialog),
            _outlineAction(
              Icons.monitor_weight_outlined,
              'Log weight',
              _showWeightDialog,
            ),
            _outlineAction(Icons.mood, 'Log mood', _openMoodLog),
            _outlineAction(Icons.add_chart, 'Log symptoms', _openSymptomDialog),
            _outlineAction(
              Icons.bedtime_outlined,
              'Log sleep',
              _showSleepDialog,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(height: 1, color: _border),
      ],
    ),
  );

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
                  : Icons.phone_android_rounded,
              size: 13,
              color: _pendingSyncCount > 0 ? MatCareTheme.warning : _green,
            ),
            const SizedBox(width: 4),
            Text(
              _pendingSyncCount > 0
                  ? '$_pendingSyncCount waiting to sync'
                  : _t(
                      'Saved securely on this device',
                      'Imehifadhiwa kwa usalama kwenye kifaa hiki',
                    ),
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
                  tooltip: 'Remove one glass from today’s personal log',
                  icon: const Icon(Icons.remove_circle_outline, size: 18),
                  onPressed: _wellness.waterGlasses > 0
                      ? () => _quickWater(-1)
                      : null,
                  color: _softPink,
                ),
                Text(
                  '${_wellness.waterGlasses}/8',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  tooltip: 'Add one glass to today’s personal log',
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  onPressed: () => _quickWater(1),
                  color: _softPink,
                ),
              ],
            ),
            Text(
              'Water glasses today',
              style: TextStyle(fontSize: 10.5, color: _muted),
            ),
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
                  _wellness.sleepHours > 0
                      ? '${_wellness.sleepHours.toStringAsFixed(1)} hrs'
                      : 'Log sleep',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _wellness.sleepHours > 0
                        ? MatCareTheme.textColor(context)
                        : _softPink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Sleep recorded',
                  style: TextStyle(fontSize: 10.5, color: _muted),
                ),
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
          _trackerEmpty(
            Icons.monitor_weight_outlined,
            'No weight logged yet',
            'Log a reading to track your maternal weight.',
          )
        else ...[
          Text(
            _latestWeight!.display,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: MatCareTheme.textColor(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Recorded ${DateFormat('d MMM yyyy, h:mm a').format(_latestWeight!.recordedAt)}',
            style: TextStyle(fontSize: 10.5, color: _muted),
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
          _trackerEmpty(
            Icons.favorite_outline,
            'No BP readings yet',
            'Record a reading to keep it with your health notes.',
          )
        else ...[
          Text(
            _latestBp!.display,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Recorded ${DateFormat('d MMM, h:mm a').format(_latestBp!.recordedAt)}',
            style: TextStyle(fontSize: 10.5, color: _muted),
          ),
        ],
        const SizedBox(height: 5),
        Text(
          'MatCare does not interpret blood pressure readings. Discuss them with your maternity clinician.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: _muted),
        ),
      ],
    ),
  );
  Widget _moodTab() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_latestMood == null)
          _trackerEmpty(
            Icons.mood_outlined,
            'Mood check-in',
            'Your emotional wellbeing matters. Tap below to log today’s mood.',
          )
        else ...[
          Text(
            _latestMood!.mood,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: MatCareTheme.textColor(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Logged ${DateFormat('d MMM, h:mm a').format(_latestMood!.recordedAt)}',
            style: TextStyle(fontSize: 10.5, color: _muted),
          ),
        ],
      ],
    ),
  );

  Widget _symptomsTab() {
    if (_latestSymptoms == null || _latestSymptoms!.symptoms.isEmpty) {
      return _trackerEmpty(
        Icons.healing_outlined,
        'No symptoms logged today',
        'Record any discomfort so your midwife or OB-GYN can review.',
      );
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
                  label: Text(
                    s,
                    style: TextStyle(
                      fontSize: 11,
                      color: MatCareTheme.textColor(context),
                    ),
                  ),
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

  Widget _trackerEmpty(IconData icon, String title, String subtitle) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: _softPink, size: 25),
        SizedBox(height: 7),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: MatCareTheme.textColor(context),
          ),
        ),
        SizedBox(height: 3),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _medicalDocumentsCard() {
    final recordsRepo = _resolveHealthRecordsRepository();
    final hasRemote = recordsRepo != null;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            Icons.folder_shared_outlined,
            'Medical documents',
            hasRemote
                ? 'Requires sign-in; uploaded files are account-linked.'
                : 'Keep a list of records you need for your visits.',
          ),
          const SizedBox(height: 8),
          if (hasRemote && _healthRecordsError != null) ...[
            Text(
              _healthRecordsError!,
              style: TextStyle(color: _orange, fontSize: 11, height: 1.4),
            ),
            if (_healthRecords.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _t(
                    'Showing the last saved document list. Uploaded files remain in private cloud storage.',
                    'Inaonyesha orodha ya mwisho ya nyaraka iliyohifadhiwa. Faili zilizopakiwa bado ziko kwenye hifadhi salama ya mtandaoni.',
                  ),
                  style: TextStyle(color: _muted, fontSize: 10, height: 1.4),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _reloadCloudDocuments,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry loading documents'),
              ),
            ),
          ],
          if (_healthRecords.isEmpty &&
              _medicalDocuments.isEmpty &&
              (_healthRecordsError == null || !hasRemote))
            Text(
              'No documents added yet. Add a document name or reference to keep it on your checklist.',
              style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
            )
          else ...[
            ..._healthRecords.map(
              (record) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.cloud_done_outlined, color: _softPink),
                title: Text(
                  record.title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${record.category.replaceAll('_', ' ')} · ${DateFormat('d MMM y').format(record.uploadedAt)}',
                  style: TextStyle(color: _muted, fontSize: 10),
                ),
                trailing: IconButton(
                  tooltip: 'Delete document',
                  onPressed: recordsRepo == null || _healthRecordsError != null
                      ? null
                      : () => _deleteCloudDocument(record, recordsRepo),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ),
            ),
            ..._medicalDocuments.map(
              (name) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.description_outlined, color: _softPink),
                title: Text(name, style: const TextStyle(fontSize: 12)),
                trailing: IconButton(
                  tooltip: 'Remove document',
                  onPressed: () => _removeLocalDocument(name),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _addMedicalDocument,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(
                hasRemote ? 'Upload medical document' : 'Add medical document',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addMedicalDocument() async {
    final controller = TextEditingController();
    String selectedCategory = 'antenatal_card';
    final recordsRepo = _resolveHealthRecordsRepository();
    PlatformFile? selectedFile;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            recordsRepo != null
                ? 'Upload medical document'
                : 'Add medical document',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                autofocus: recordsRepo == null,
                decoration: const InputDecoration(
                  labelText: 'Document name or reference',
                  hintText: 'e.g. Antenatal card',
                ),
              ),
              if (recordsRepo != null) ...[
                const Text(
                  'The selected file is uploaded to private MatCare cloud storage linked to your signed-in account. Delete cloud documents from this screen.',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: const [
                        'pdf',
                        'jpg',
                        'jpeg',
                        'png',
                        'webp',
                      ],
                      withData: true,
                    );
                    if (result == null || result.files.isEmpty) return;
                    final file = result.files.single;
                    if (file.size > 15 * 1024 * 1024) {
                      _message('Choose a file smaller than 15 MB.');
                      return;
                    }
                    setDialogState(() => selectedFile = file);
                    if (controller.text.trim().isEmpty) {
                      final dot = file.name.lastIndexOf('.');
                      controller.text = dot > 0
                          ? file.name.substring(0, dot)
                          : file.name;
                    }
                  },
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    selectedFile?.name ?? 'Choose PDF or image (max 15 MB)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(
                      value: 'antenatal_card',
                      child: Text('Antenatal card'),
                    ),
                    DropdownMenuItem(
                      value: 'lab_result',
                      child: Text('Lab result'),
                    ),
                    DropdownMenuItem(
                      value: 'scan',
                      child: Text('Ultrasound scan'),
                    ),
                    DropdownMenuItem(
                      value: 'prescription',
                      child: Text('Prescription'),
                    ),
                    DropdownMenuItem(
                      value: 'other',
                      child: Text('Other document'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedCategory = val);
                    }
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: recordsRepo != null && selectedFile?.bytes == null
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text(
                recordsRepo == null ? 'Save reference' : 'Upload document',
              ),
            ),
          ],
        ),
      ),
    );

    final enteredName = controller.text.trim();
    final selectedName = selectedFile?.name;
    final name = enteredName.isNotEmpty
        ? enteredName
        : selectedName == null
        ? ''
        : selectedName.substring(
            0,
            selectedName.lastIndexOf('.') > 0
                ? selectedName.lastIndexOf('.')
                : selectedName.length,
          );
    controller.dispose();

    if (saved == true && name.isNotEmpty) {
      if (recordsRepo != null) {
        try {
          final file = selectedFile;
          final bytes = file?.bytes;
          if (file == null || bytes == null) return;
          await recordsRepo.uploadBytes(
            bytes: bytes,
            fileName: file.name,
            title: name,
            category: selectedCategory,
          );
          await _loadHealthData();
          if (mounted) _message('Document uploaded to private cloud storage.');
        } catch (_) {
          if (mounted) {
            _message(
              'Upload failed. Check the file and your connection, then try again.',
            );
          }
        }
      } else {
        final updated = [..._medicalDocuments, name];
        await MaternalHealthStorage.saveLocalDocumentReferences(updated);
        if (mounted) setState(() => _medicalDocuments = updated);
      }
    }
  }

  Future<void> _removeLocalDocument(String name) async {
    final updated = List<String>.from(_medicalDocuments)..remove(name);
    await MaternalHealthStorage.saveLocalDocumentReferences(updated);
    if (mounted) setState(() => _medicalDocuments = updated);
  }

  Future<void> _deleteCloudDocument(
    HealthRecord record,
    HealthRecordsRepository repository,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete uploaded document?'),
        content: Text(
          'Permanently delete "${record.title}" from your MatCare account and private cloud storage? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete document'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await repository.delete(record.id);
      await _loadHealthData();
      if (mounted) _message('Document deleted.');
    } catch (_) {
      if (mounted) {
        _message(
          'Could not delete the document. It is still listed; check your connection and retry.',
        );
      }
    }
  }

  Widget _birthPrepCard(bool latePregnancy) => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.baby_changing_station_rounded, color: _softPink),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Birth plan & hospital bag',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            if (latePregnancy) _pill('START NOW', _pink),
          ],
        ),
        SizedBox(height: 7),
        Text(
          'Save your preferences and prepare essentials for mum, baby and your birth companion.',
          style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: Text(
                'Hospital bag checklist',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${_packedBagItems.length}/${_bagItems.length} packed',
              style: TextStyle(color: _softPink, fontSize: 11),
            ),
          ],
        ),
        SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: _bagItems.isEmpty
                ? 0
                : _packedBagItems.length / _bagItems.length,
            minHeight: 6,
            backgroundColor: _border,
            color: _pink,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showBirthPlanEditor,
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: Text(
                  _birthPlan.isEmpty ? 'Create birth plan' : 'Edit birth plan',
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: FilledButton.icon(
                onPressed: _showBagChecklist,
                icon: const Icon(Icons.checklist_rounded, size: 18),
                label: const Text('View checklist'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _showBirthPlanEditor() async {
    final controllers = <String, TextEditingController>{
      'Birth preferences': TextEditingController(
        text: _birthPlan['Birth preferences'] ?? '',
      ),
      'Birth companion': TextEditingController(
        text: _birthPlan['Birth companion'] ?? '',
      ),
      'Questions for my care team': TextEditingController(
        text: _birthPlan['Questions for my care team'] ?? '',
      ),
    };
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _surface,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Birth plan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Georgia',
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Write down preferences to discuss with your maternity team. Plans may need to change for safety.',
                style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 14),
              for (final entry in controllers.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: entry.value,
                    maxLines: entry.key == 'Birth preferences' ? 3 : 2,
                    decoration: InputDecoration(
                      labelText: entry.key,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save birth plan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(
        () => _birthPlan
          ..clear()
          ..addEntries(
            controllers.entries
                .where((e) => e.value.text.trim().isNotEmpty)
                .map((e) => MapEntry(e.key, e.value.text.trim())),
          ),
      );
      _message('Birth plan saved on this device.');
    }
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _showBagChecklist() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _surface,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hospital bag checklist',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Georgia',
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Add, rename, remove or mark items as packed.',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final item in _bagItems)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Checkbox(
                            value: _packedBagItems.contains(item),
                            activeColor: _pink,
                            onChanged: (value) => setSheetState(
                              () => value == true
                                  ? _packedBagItems.add(item)
                                  : _packedBagItems.remove(item),
                            ),
                          ),
                          title: Text(
                            item,
                            style: const TextStyle(fontSize: 13),
                          ),
                          trailing: Wrap(
                            spacing: 0,
                            children: [
                              IconButton(
                                tooltip: 'Rename item',
                                onPressed: () async {
                                  final updated = await _editBagItem(item);
                                  if (updated != null &&
                                      updated.isNotEmpty &&
                                      mounted) {
                                    setSheetState(() {
                                      final index = _bagItems.indexOf(item);
                                      _bagItems[index] = updated;
                                      if (_packedBagItems.remove(item)) {
                                        _packedBagItems.add(updated);
                                      }
                                    });
                                  }
                                },
                                icon: const Icon(Icons.edit_outlined, size: 19),
                              ),
                              IconButton(
                                tooltip: 'Remove item',
                                onPressed: () => setSheetState(() {
                                  _bagItems.remove(item);
                                  _packedBagItems.remove(item);
                                }),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 19,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final item = await _editBagItem();
                      if (item != null && item.isNotEmpty && mounted) {
                        setSheetState(() => _bagItems.add(item));
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add checklist item'),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      setState(() {});
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<String?> _editBagItem([String? existing]) async {
    final controller = TextEditingController(text: existing ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          existing == null ? 'Add checklist item' : 'Rename checklist item',
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Item name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Widget _postpartumCard() => _card(
    child: InkWell(
      onTap: _openPostpartumDashboard,
      borderRadius: BorderRadius.circular(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.family_restroom_rounded, color: _green),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Postpartum & newborn',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                SizedBox(height: 4),
                Text(
                  'Track fourth-trimester recovery, EPDS wellness screening, and newborn feeding logs.',
                  style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: _muted),
        ],
      ),
    ),
  );

  Widget _offlineBanner() => Container(
    padding: EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _tinted,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _green.withValues(alpha: .5)),
    ),
    child: Row(
      children: [
        Icon(Icons.cloud_off_rounded, color: _green),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'You’re offline. Logs and checklists stay on this device and can sync when you reconnect.',
            style: TextStyle(fontSize: 11, height: 1.4),
          ),
        ),
      ],
    ),
  );

  Widget _card({required Widget child}) => Material(
    color: _surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: _border),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget _cardTitle(IconData icon, String title, String subtitle) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _softPink, size: 20),
      ),
      SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _pill(String label, Color color) => Container(
    padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withValues(alpha: .7)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: color == _pink ? _softPink : color,
        fontSize: 9,
        fontWeight: FontWeight.bold,
        letterSpacing: .7,
      ),
    ),
  );

  Widget _outlineAction(IconData icon, String label, VoidCallback onTap) =>
      OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 15),
        label: Text(label, style: const TextStyle(fontSize: 10)),
        style: OutlinedButton.styleFrom(
          foregroundColor: _softPink,
          side: BorderSide(color: _border),
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
      );

  void _showSosSheet() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: _surface,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.sos_rounded, color: _danger, size: 28),
              SizedBox(width: 10),
              Text(
                'Emergency help',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Georgia',
                ),
              ),
            ],
          ),
          SizedBox(height: 9),
          Text(
            'MatCare does not contact anyone automatically or dispatch emergency services. Use Emergency SOS to call a listed number or your saved trusted contact.',
            style: TextStyle(color: _muted, height: 1.5),
          ),
          SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _danger),
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(this.context).pushNamed('/sos');
              },
              icon: Icon(Icons.sos),
              label: Text('Open Emergency SOS'),
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _showAppointmentForm([AppointmentItem? existing]) async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(
      text: existing?.title ?? 'Antenatal visit',
    );
    final facility = TextEditingController(text: existing?.facility ?? '');
    final provider = TextEditingController(text: existing?.provider ?? '');
    DateTime date =
        existing?.dateTime ?? DateTime.now().add(const Duration(days: 7));
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _surface,
          title: Text(
            existing == null ? 'Add appointment' : 'Edit appointment',
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Visit type'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a visit type.'
                        : null,
                  ),
                  TextFormField(
                    controller: facility,
                    decoration: const InputDecoration(
                      labelText: 'Facility (optional)',
                    ),
                  ),
                  TextFormField(
                    controller: provider,
                    decoration: const InputDecoration(
                      labelText: 'Clinician (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Date and time'),
                    subtitle: Text(
                      DateFormat('EEE, d MMM y · h:mm a').format(date),
                    ),
                    trailing: const Icon(Icons.calendar_today_outlined),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 1),
                        ),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDate: date,
                      );
                      if (picked == null || !context.mounted) return;
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(date),
                      );
                      if (time != null) {
                        setDialogState(
                          () => date = DateTime(
                            picked.year,
                            picked.month,
                            picked.day,
                            time.hour,
                            time.minute,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final item = AppointmentItem(
                  id:
                      existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title.text.trim(),
                  provider: provider.text.trim(),
                  facility: facility.text.trim(),
                  dateTime: date,
                );
                try {
                  final repo = _resolveAppointmentRepository();
                  await repo.save(item);
                } catch (_) {
                  debugPrint('Failed to save appointment to repository.');
                }
                await MaternalHealthStorage.saveAppointment(item);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    facility.dispose();
    provider.dispose();
    if (saved == true) {
      await _loadHealthData();
      if (mounted) _message('Appointment saved.');
    }
  }

  Future<void> _showAppointmentActions(AppointmentItem appointment) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _surface,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit or reschedule'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: Icon(Icons.cancel_outlined, color: _danger),
              title: Text('Cancel appointment'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == 'edit') {
      await _showAppointmentForm(appointment);
      return;
    }
    if (action == 'delete') {
      if (!mounted) return;
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Cancel this appointment?'),
              content: const Text('This will cancel the appointment.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Keep'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Cancel appointment'),
                ),
              ],
            ),
          ) ??
          false;
      if (confirmed) {
        try {
          final repo = _resolveAppointmentRepository();
          await repo.cancel(appointment.id);
        } catch (_) {
          debugPrint('Failed to cancel appointment in repository.');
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
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: const Text('Record blood pressure'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: systolic,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Systolic (top number)',
                hintText: 'e.g. 118',
              ),
            ),
            TextField(
              controller: diastolic,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Diastolic (bottom number)',
                hintText: 'e.g. 76',
              ),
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
              final top = int.tryParse(systolic.text) ?? 0;
              final bottom = int.tryParse(diastolic.text) ?? 0;
              if (top < 50 ||
                  top > 250 ||
                  bottom < 30 ||
                  bottom > 150 ||
                  bottom >= top) {
                _message(
                  'Enter a plausible reading with a top number higher than the bottom number.',
                );
                return;
              }
              final reading = BloodPressureReading(
                systolic: top,
                diastolic: bottom,
                recordedAt: DateTime.now(),
              );
              try {
                await MaternalHealthStorage.saveBloodPressure(reading);
              } catch (_) {
                if (mounted) {
                  _message('We could not save this reading. Please try again.');
                }
                return;
              }
              if (!mounted || !dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              final pending =
                  (await MaternalHealthStorage.getPendingSyncActions()).length;
              if (!mounted) return;
              setState(() {
                _latestBp = reading;
                _pendingSyncCount = pending;
              });
              _message(
                'Reading saved locally: $top/$bottom mmHg. Discuss readings with your maternity clinician.',
              );
              if (WorkerApiClient.canUseRemoteApi) _syncPendingRecords();
            },
            child: const Text('Save reading'),
          ),
        ],
      ),
    ).whenComplete(() {
      systolic.dispose();
      diastolic.dispose();
    });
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
          title: Text(
            'Record weight',
            style: TextStyle(color: MatCareTheme.textColor(context)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                style: TextStyle(color: MatCareTheme.textColor(context)),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Weight ($selectedUnit)',
                  hintText: selectedUnit == 'kg' ? 'e.g. 68.5' : 'e.g. 150.0',
                  hintStyle: TextStyle(color: MatCareTheme.mutedColor(context)),
                  labelStyle: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('kg'),
                    selected: selectedUnit == 'kg',
                    onSelected: (val) =>
                        setDialogState(() => selectedUnit = 'kg'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('lb'),
                    selected: selectedUnit == 'lb',
                    onSelected: (val) =>
                        setDialogState(() => selectedUnit = 'lb'),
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
                final pending =
                    (await MaternalHealthStorage.getPendingSyncActions())
                        .length;
                if (!mounted) return;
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
    ).whenComplete(controller.dispose);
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
          Text(
            'How are you feeling?',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              fontFamily: 'Georgia',
              color: MatCareTheme.textColor(context),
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
                  label: Text(
                    mood,
                    style: TextStyle(color: MatCareTheme.textColor(context)),
                  ),
                  backgroundColor: _latestMood?.mood == mood
                      ? _softPink.withValues(alpha: 0.25)
                      : _background,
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
                    final pending =
                        (await MaternalHealthStorage.getPendingSyncActions())
                            .length;
                    if (mounted) {
                      setState(() {
                        _latestMood = reading;
                        _pendingSyncCount = pending;
                      });
                      _message('Mood logged: $mood');
                      if (WorkerApiClient.canUseRemoteApi) {
                        _syncPendingRecords();
                      }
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
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.of(context).viewInsets.bottom + 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Log symptoms today',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Georgia',
                  color: MatCareTheme.textColor(context),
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
                    label: Text(
                      symptom,
                      style: TextStyle(color: MatCareTheme.textColor(context)),
                    ),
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
                    final pending =
                        (await MaternalHealthStorage.getPendingSyncActions())
                            .length;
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
                      if (WorkerApiClient.canUseRemoteApi) {
                        _syncPendingRecords();
                      }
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
    ).whenComplete(controller.dispose);
  }

  void _openDoctorSummarySheet() {
    DoctorVisitSummarySheet.show(context);
  }

  void _openClinicalChecklist() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ClinicalChecklistScreen(pregnancyWeek: widget.pregnancyWeek),
      ),
    );
  }

  void _openBirthPlan() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const BirthPlanScreen()));
  }

  void _openPostpartumDashboard() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PostpartumDashboardScreen()),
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
          final bool targetReached = sessionKicks >= 10;
          final bool twoHoursPassed =
              secondsElapsed >= 7200; // 2 hours in seconds
          final bool needsAdvicePrompt =
              twoHoursPassed || (secondsElapsed >= 3600 && sessionKicks < 5);

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
            child: SingleChildScrollView(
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
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _softPink.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'ACOG Standard: Count 10 kicks in up to 2 hours',
                      style: TextStyle(
                        color: _pink,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Session duration: $mins:$secs / 120:00',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (sessionKicks / 10).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: _softPink.withValues(alpha: 0.15),
                      color: targetReached ? const Color(0xFF2E7D32) : _pink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '$sessionKicks / 10',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                      color: targetReached
                          ? const Color(0xFF2E7D32)
                          : _softPink,
                    ),
                  ),
                  Text(
                    targetReached
                        ? 'ACOG target completed!'
                        : 'movements counted',
                    style: TextStyle(
                      color: targetReached ? const Color(0xFF2E7D32) : _muted,
                      fontWeight: targetReached
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  if (targetReached) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF2E7D32)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF2E7D32),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Goal reached! 10 movements logged in $mins:$secs. Active movement indicates good fetal oxygenation.',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2E7D32),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (!targetReached && needsAdvicePrompt) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE65100).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE65100)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: Color(0xFFE65100),
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'Reduced Movement Protocol',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFE65100),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Have a glass of cold water, rest on your left side. If movements remain low, contact your provider.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: MatCareTheme.textColor(context),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFE65100),
                                side: const BorderSide(
                                  color: Color(0xFFE65100),
                                ),
                              ),
                              onPressed: () async {
                                final opened = await launchUrl(
                                  Uri.parse('tel:911'),
                                );
                                if (!opened && context.mounted) {
                                  Navigator.of(context).pushNamed('/sos');
                                }
                              },
                              icon: const Icon(Icons.call, size: 16),
                              label: const Text('Contact Provider / Triage'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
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
                        backgroundColor: targetReached
                            ? const Color(0xFF2E7D32)
                            : _pink,
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.touch_app_rounded, size: 34),
                          SizedBox(height: 4),
                          Text(
                            'TAP TO COUNT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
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
                                await MaternalHealthStorage.saveKickSession(
                                  log,
                                );
                                final pending =
                                    (await MaternalHealthStorage.getPendingSyncActions())
                                        .length;
                                if (mounted) {
                                  setState(() {
                                    _kickCount = sessionKicks;
                                    _pendingSyncCount = pending;
                                  });
                                  final clinicalNote = sessionKicks < 10
                                      ? ' Session saved: $sessionKicks kicks. Clinical tip: Have a glass of cold water, rest on your left side. If movements remain low, contact your provider.'
                                      : ' Session saved: 10 kicks in $mins:$secs (ACOG goal reached).';
                                  _message(clinicalNote);
                                  if (WorkerApiClient.canUseRemoteApi) {
                                    _syncPendingRecords();
                                  }
                                }
                              },
                        child: const Text('Save session'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Clinical reminder: Most babies achieve 10 kicks within 2 hours. If fewer than 10 kicks occur in 2 hours after resting on left side and drinking water, promptly notify your doctor or midwife.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _softPink,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      sessionTimer?.cancel();
    });
  }

  bool _meets511Rule(List<ContractionLog> logs) {
    if (logs.length < 3) return false;
    final now = DateTime.now();
    final recent = logs
        .where((c) => now.difference(c.recordedAt).inMinutes.abs() <= 120)
        .toList();
    if (recent.length < 3) return false;

    final withInterval = recent
        .where((c) => c.intervalSeconds != null && c.intervalSeconds! > 0)
        .toList();
    if (withInterval.isEmpty) return false;

    final avgDuration =
        recent.map((c) => c.durationSeconds).reduce((a, b) => a + b) /
        recent.length;
    final avgInterval =
        withInterval.map((c) => c.intervalSeconds!).reduce((a, b) => a + b) /
        withInterval.length;
    final timeSpan = recent.first.recordedAt
        .difference(recent.last.recordedAt)
        .inMinutes
        .abs();

    // 5-1-1 Rule: ~5 min apart (<= 330s), ~1 min long (>= 45s), for ~1 hr (timeSpan >= 45m or 3+ consistent logs)
    final durationMet = avgDuration >= 45;
    final intervalMet = avgInterval <= 330;
    final durationOrCountMet = timeSpan >= 45 || recent.length >= 3;

    return durationMet && intervalMet && durationOrCountMet;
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
          final is511Met = _meets511Rule(_contractions);

          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            child: SingleChildScrollView(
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
                    'Use this timer to record durations and intervals. Track contractions against the 5-1-1 labor guideline.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (is511Met) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _danger.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _danger, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: _danger,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '5-1-1 Guideline Met',
                                  style: TextStyle(
                                    color: _danger,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'You\'ve met the 5-1-1 guideline — contact your labor & delivery triage unit or midwife.',
                            style: TextStyle(
                              color: MatCareTheme.textColor(context),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 48,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _danger,
                                      foregroundColor:
                                          MatCareTheme.onAccentColor(context),
                                    ),
                                    onPressed: () async {
                                      final opened = await launchUrl(
                                        Uri.parse('tel:911'),
                                      );
                                      if (!opened && context.mounted) {
                                        Navigator.of(context).pushNamed('/sos');
                                      }
                                    },
                                    icon: const Icon(Icons.call, size: 16),
                                    label: const Text(
                                      'Call Triage / 911',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SizedBox(
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _danger,
                                      side: BorderSide(color: _danger),
                                    ),
                                    onPressed: () =>
                                        Navigator.of(context).pushNamed('/sos'),
                                    icon: const Icon(
                                      Icons.sos_rounded,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Emergency SOS',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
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
                          isTracking
                              ? 'Timing contraction...'
                              : 'Ready to start',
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
                          contractionTimer = Timer.periodic(
                            const Duration(seconds: 1),
                            (_) {
                              if (context.mounted) {
                                setSheetState(() => contractionDuration++);
                              }
                            },
                          );
                          setSheetState(() {});
                        } else {
                          contractionTimer?.cancel();
                          isTracking = false;
                          final duration = contractionDuration;
                          contractionDuration = 0;

                          final startedAt =
                              contractionStartTime ?? DateTime.now();
                          int? interval;
                          if (_contractions.isNotEmpty) {
                            interval = startedAt
                                .difference(_contractions.first.recordedAt)
                                .inSeconds;
                          }

                          final log = ContractionLog(
                            durationSeconds: duration,
                            intervalSeconds: interval,
                            recordedAt: startedAt,
                          );

                          await MaternalHealthStorage.saveContraction(log);
                          final updated =
                              await MaternalHealthStorage.getContractionHistory();
                          final pending =
                              (await MaternalHealthStorage.getPendingSyncActions())
                                  .length;

                          if (mounted) {
                            setState(() {
                              _contractions = updated;
                              _pendingSyncCount = pending;
                            });
                            if (WorkerApiClient.canUseRemoteApi) {
                              _syncPendingRecords();
                            }
                          }
                          if (context.mounted) {
                            setSheetState(() {});
                          }
                        }
                      },
                      icon: Icon(
                        isTracking
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        isTracking ? 'STOP CONTRACTION' : 'START CONTRACTION',
                      ),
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
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: _border),
                        itemBuilder: (context, index) {
                          final item = _contractions[index];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.circle, size: 8, color: _pink),
                            title: Text(
                              'Duration: ${item.durationDisplay}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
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
                    '5-1-1 Rule Guideline: When contractions are 5 minutes apart, lasting 1 minute each, for 1 full hour, contact your labor & delivery triage unit or midwife.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _softPink,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      contractionTimer?.cancel();
    });
  }
}
