import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/birth_plan_model.dart';
import '../models/maternal_profile.dart';
import '../services/birth_plan_pdf_service.dart';
import '../services/birth_plan_storage.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';

/// Interactive Birth Plan Questionnaire and Preferences Builder.
/// Allows expectant mothers to toggle labor, pain management, delivery,
/// and newborn care wishes, with one-tap export to a hospital-bag-ready PDF.
class BirthPlanScreen extends StatefulWidget {
  const BirthPlanScreen({super.key});

  @override
  State<BirthPlanScreen> createState() => _BirthPlanScreenState();
}

class _BirthPlanScreenState extends State<BirthPlanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isSaving = false;
  late BirthPlan _plan;

  // Form Controllers for Profile Details
  final TextEditingController _motherNameController = TextEditingController();
  final TextEditingController _partnerController = TextEditingController();
  final TextEditingController _providerController = TextEditingController();
  final TextEditingController _facilityController = TextEditingController();
  final TextEditingController _wishesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _motherNameController.dispose();
    _partnerController.dispose();
    _providerController.dispose();
    _facilityController.dispose();
    _wishesController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final loaded = await BirthPlanStorage.loadBirthPlan();
    final profile = await OnboardingStorage.loadProfileDraft();

    String mother = loaded.motherName;
    String? edd = loaded.estimatedDueDate;
    String? blood = loaded.bloodType;

    if (mother.isEmpty && profile.userName != null) {
      mother = profile.userName!;
    }
    if (edd == null && profile.dueDate != null) {
      edd = DateFormat('d MMM yyyy').format(profile.dueDate!);
    }
    if (blood == null && profile.bloodType != null) {
      blood = profile.bloodType!.display;
    }

    _plan = loaded.copyWith(
      motherName: mother,
      estimatedDueDate: edd,
      bloodType: blood,
    );

    _motherNameController.text = _plan.motherName;
    _partnerController.text = _plan.partnerOrSupport ?? '';
    _providerController.text = _plan.providerName ?? '';
    _facilityController.text = _plan.facilityName ?? '';
    _wishesController.text = _plan.specialWishes;

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _savePlan({bool showToast = true}) async {
    setState(() => _isSaving = true);
    final updated = _plan.copyWith(
      motherName: _motherNameController.text.trim(),
      partnerOrSupport: _partnerController.text.trim(),
      providerName: _providerController.text.trim(),
      facilityName: _facilityController.text.trim(),
      specialWishes: _wishesController.text.trim(),
      updatedAt: DateTime.now(),
    );
    _plan = updated;
    await BirthPlanStorage.saveBirthPlan(updated);
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (showToast) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Birth plan saved! Ready for your hospital bag.'),
          backgroundColor: MatCareTheme.successText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _exportPdf() async {
    await _savePlan(showToast: false);
    if (!mounted) return;
    try {
      await BirthPlanPdfService.printOrPreview(context, _plan);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not generate PDF: $e'),
          backgroundColor: MatCareTheme.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _sharePdf() async {
    await _savePlan(showToast: false);
    if (!mounted) return;
    try {
      await BirthPlanPdfService.sharePdf(_plan);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not share PDF: $e'),
          backgroundColor: MatCareTheme.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = MatCareTheme.surfaceColor(context);
    final textColor = MatCareTheme.textColor(context);
    final mutedColor = MatCareTheme.mutedColor(context);
    final borderColor = MatCareTheme.borderColor(context);

    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      appBar: AppBar(
        title: const Text('Interactive Birth Plan'),
        elevation: 0,
        backgroundColor: surfaceColor,
        actions: [
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_outlined),
            onPressed: _isLoading ? null : _sharePdf,
          ),
          IconButton(
            tooltip: 'Print / Preview PDF',
            icon: const Icon(Icons.print_outlined),
            onPressed: _isLoading ? null : _exportPdf,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: MatCareTheme.primaryPink,
          unselectedLabelColor: mutedColor,
          indicatorColor: MatCareTheme.primaryPink,
          tabs: const [
            Tab(
              icon: Icon(Icons.badge_outlined, size: 18),
              text: 'Team & Details',
            ),
            Tab(icon: Icon(Icons.spa_outlined, size: 18), text: 'Labor & Pain'),
            Tab(
              icon: Icon(Icons.pregnant_woman_rounded, size: 18),
              text: 'Delivery',
            ),
            Tab(
              icon: Icon(Icons.child_care_rounded, size: 18),
              text: 'Newborn Care',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ResponsiveContent(
                    maxWidth: 820,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildDetailsTab(
                          surfaceColor,
                          textColor,
                          mutedColor,
                          borderColor,
                        ),
                        _buildLaborPainTab(
                          surfaceColor,
                          textColor,
                          mutedColor,
                          borderColor,
                        ),
                        _buildDeliveryTab(
                          surfaceColor,
                          textColor,
                          mutedColor,
                          borderColor,
                        ),
                        _buildNewbornTab(
                          surfaceColor,
                          textColor,
                          mutedColor,
                          borderColor,
                        ),
                      ],
                    ),
                  ),
                ),
                _buildBottomBar(surfaceColor, borderColor),
              ],
            ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Tab 1: Team & Demographics
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDetailsTab(
    Color surface,
    Color text,
    Color muted,
    Color border,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader(
          'Hospital Bag Information',
          'Key identifiers for hospital admission & triage.',
        ),
        const SizedBox(height: 12),
        _buildTextField(
          _motherNameController,
          'Mother / Expectant Parent Full Name',
          Icons.person_outline,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          _partnerController,
          'Partner / Doula / Primary Support Person',
          Icons.favorite_border,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          _providerController,
          'OB/GYN or Midwife / Clinic Group',
          Icons.medical_services_outlined,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          _facilityController,
          'Hospital or Birth Center Name',
          Icons.local_hospital_outlined,
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Clinical Pre-Admission Info',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estimated Due Date',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        Text(
                          _plan.estimatedDueDate ?? 'Not set',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Blood Type',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        Text(
                          _plan.bloodType ?? 'Not specified',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Text(
                'Group B Strep (GBS) Status',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: text,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Negative'),
                    selected: _plan.isGbsPositive == false,
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(isGbsPositive: false),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Positive (Antibiotics needed)'),
                    selected: _plan.isGbsPositive == true,
                    selectedColor: MatCareTheme.blushPink,
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(isGbsPositive: true),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Pending / Unknown'),
                    selected: _plan.isGbsPositive == null,
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(isGbsPositive: null),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Birth Setting',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['hospital', 'birth_center', 'home'].map((key) {
                  return ChoiceChip(
                    label: Text(BirthPlanLabels.birthSetting(key)),
                    selected: _plan.birthSetting == key,
                    onSelected: (val) {
                      if (val) {
                        setState(
                          () => _plan = _plan.copyWith(birthSetting: key),
                        );
                      }
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Tab 2: Labor & Pain Management
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildLaborPainTab(
    Color surface,
    Color text,
    Color muted,
    Color border,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader(
          'Pain Relief Philosophy',
          'How you wish to approach pain during labor.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['unmedicated', 'open_minded', 'epidural_preferred'].map((
            key,
          ) {
            return ChoiceChip(
              label: Text(BirthPlanLabels.painPhilosophy(key)),
              selected: _plan.painPhilosophy == key,
              onSelected: (val) {
                if (val) {
                  setState(() => _plan = _plan.copyWith(painPhilosophy: key));
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Non-Pharmacological Comfort Techniques',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 6),
              Text(
                'Check all techniques you would like your team and doula to support.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    [
                      'breathing',
                      'massage',
                      'hydrotherapy',
                      'hot_cold_packs',
                      'tens_machine',
                    ].map((key) {
                      final selected = _plan.comfortTechniques.contains(key);
                      return FilterChip(
                        label: Text(BirthPlanLabels.comfort(key)),
                        selected: selected,
                        onSelected: (val) {
                          final updated = List<String>.from(
                            _plan.comfortTechniques,
                          );
                          if (val) {
                            updated.add(key);
                          } else {
                            updated.remove(key);
                          }
                          setState(
                            () => _plan = _plan.copyWith(
                              comfortTechniques: updated,
                            ),
                          );
                        },
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Medical Pain Relief Options',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 6),
              Text(
                'Options you are open to receiving during labor.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    [
                      'nitrous_oxide',
                      'iv_pain_meds',
                      'epidural_on_request',
                      'epidural_early',
                    ].map((key) {
                      final selected = _plan.medicalPainRelief.contains(key);
                      return FilterChip(
                        label: Text(BirthPlanLabels.medicalPain(key)),
                        selected: selected,
                        onSelected: (val) {
                          final updated = List<String>.from(
                            _plan.medicalPainRelief,
                          );
                          if (val) {
                            updated.add(key);
                          } else {
                            updated.remove(key);
                          }
                          setState(
                            () => _plan = _plan.copyWith(
                              medicalPainRelief: updated,
                            ),
                          );
                        },
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Room Atmosphere & Mobility',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    [
                      'dim_lights',
                      'play_music',
                      'wear_own_clothes',
                      'essential_oils',
                    ].map((key) {
                      final selected = _plan.atmospherePreferences.contains(
                        key,
                      );
                      return FilterChip(
                        label: Text(BirthPlanLabels.atmosphere(key)),
                        selected: selected,
                        onSelected: (val) {
                          final updated = List<String>.from(
                            _plan.atmospherePreferences,
                          );
                          if (val) {
                            updated.add(key);
                          } else {
                            updated.remove(key);
                          }
                          setState(
                            () => _plan = _plan.copyWith(
                              atmospherePreferences: updated,
                            ),
                          );
                        },
                      );
                    }).toList(),
              ),
              const Divider(height: 24),
              Text(
                'Movement in Labor',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    [
                      'walking',
                      'birthing_ball',
                      'shower_tub',
                      'free_movement',
                    ].map((key) {
                      final selected = _plan.mobilityPreferences.contains(key);
                      return FilterChip(
                        label: Text(BirthPlanLabels.mobility(key)),
                        selected: selected,
                        onSelected: (val) {
                          final updated = List<String>.from(
                            _plan.mobilityPreferences,
                          );
                          if (val) {
                            updated.add(key);
                          } else {
                            updated.remove(key);
                          }
                          setState(
                            () => _plan = _plan.copyWith(
                              mobilityPreferences: updated,
                            ),
                          );
                        },
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Tab 3: Delivery & Pushing
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDeliveryTab(
    Color surface,
    Color text,
    Color muted,
    Color border,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader(
          'Pushing & Birth Positions',
          'Positions you prefer to use when pushing baby out.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              [
                'instinctive',
                'squatting',
                'hands_and_knees',
                'side_lying',
                'birthing_stool',
              ].map((key) {
                final selected = _plan.pushingPositions.contains(key);
                return FilterChip(
                  label: Text(BirthPlanLabels.pushingPosition(key)),
                  selected: selected,
                  onSelected: (val) {
                    final updated = List<String>.from(_plan.pushingPositions);
                    if (val) {
                      updated.add(key);
                    } else {
                      updated.remove(key);
                    }

                    setState(
                      () => _plan = _plan.copyWith(pushingPositions: updated),
                    );
                  },
                );
              }).toList(),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Perineal Care & Episiotomy',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Warm Perineal Compresses & Massage'),
                subtitle: const Text(
                  'Support tissue stretching to reduce tearing risk.',
                ),
                value: _plan.perinealSupport,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(perinealSupport: val),
                ),
              ),
              const Divider(),
              Text(
                'Episiotomy Stance',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: text,
                ),
              ),
              const SizedBox(height: 6),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Avoid unless emergency (prefer natural tear)',
                ),
                value: 'avoid_unless_emergency',
                groupValue: _plan.episiotomyPreference,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(episiotomyPreference: val),
                ),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Clinician discretion'),
                value: 'doctor_discretion',
                groupValue: _plan.episiotomyPreference,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(episiotomyPreference: val),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Umbilical Cord Clamping & Cutting',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 10),
              Text(
                'Cord Clamping Timing:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: text,
                ),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Delayed until pulsating stops'),
                subtitle: const Text(
                  'Maximizes neonatal iron stores and stem cell transfer.',
                ),
                value: 'delayed_pulsating',
                groupValue: _plan.cordClamping,
                onChanged: (val) =>
                    setState(() => _plan = _plan.copyWith(cordClamping: val)),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Delayed at least 60 seconds (WHO standard)'),
                value: 'delayed_60s',
                groupValue: _plan.cordClamping,
                onChanged: (val) =>
                    setState(() => _plan = _plan.copyWith(cordClamping: val)),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Immediate clamping'),
                value: 'immediate',
                groupValue: _plan.cordClamping,
                onChanged: (val) =>
                    setState(() => _plan = _plan.copyWith(cordClamping: val)),
              ),
              const Divider(),
              Text(
                'Cord Cut By:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: text,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: ['partner', 'mother', 'clinician'].map((key) {
                  return ChoiceChip(
                    label: Text(BirthPlanLabels.cordCutBy(key)),
                    selected: _plan.cordCutBy == key,
                    onSelected: (val) {
                      if (val) {
                        setState(() => _plan = _plan.copyWith(cordCutBy: key));
                      }
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Tab 4: Newborn Care & Cesarean Wishes
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildNewbornTab(
    Color surface,
    Color text,
    Color muted,
    Color border,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader(
          'The Golden Hour',
          'First 60 minutes after birth for bonding and thermoregulation.',
        ),
        const SizedBox(height: 12),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Immediate Undisturbed Skin-to-Skin'),
                subtitle: const Text(
                  'Place baby directly on mother’s bare chest immediately after delivery; weigh and measure afterwards.',
                ),
                value: _plan.immediateSkinToSkin,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(immediateSkinToSkin: val),
                ),
              ),
              const Divider(),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Exclusive Feeding Guard'),
                subtitle: const Text(
                  'No formula, water, or pacifiers without prior maternal medical discussion and consent.',
                ),
                value: _plan.noPacifiersOrFormulaWithoutConsent,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(
                    noPacifiersOrFormulaWithoutConsent: val,
                  ),
                ),
              ),
              const Divider(),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('24/7 Rooming-In'),
                subtitle: const Text(
                  'Baby stays in mother’s room continuously rather than going to nursery.',
                ),
                value: _plan.roomingIn247,
                onChanged: (val) =>
                    setState(() => _plan = _plan.copyWith(roomingIn247: val)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Routine Newborn Medications',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 12),
              Text(
                'Vitamin K (Prevents Hemorrhagic Disease of the Newborn):',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Standard Injection'),
                    selected: _plan.vitaminKPreference == 'injection',
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(
                        vitaminKPreference: 'injection',
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Oral Dosing'),
                    selected: _plan.vitaminKPreference == 'oral',
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(vitaminKPreference: 'oral'),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Decline'),
                    selected: _plan.vitaminKPreference == 'decline',
                    onSelected: (val) => setState(
                      () =>
                          _plan = _plan.copyWith(vitaminKPreference: 'decline'),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Text(
                'Antibiotic Eye Ointment (Erythromycin):',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Delay 1h for Eye Contact'),
                    selected: _plan.eyeOintmentPreference == 'delay_one_hour',
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(
                        eyeOintmentPreference: 'delay_one_hour',
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Standard Immediate'),
                    selected: _plan.eyeOintmentPreference == 'standard',
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(
                        eyeOintmentPreference: 'standard',
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Decline'),
                    selected: _plan.eyeOintmentPreference == 'decline',
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(
                        eyeOintmentPreference: 'decline',
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Text(
                'First Bath Timing (Vernix Preservation):',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Delay 24+ Hours (ACOG recommended)'),
                    selected: _plan.newbornBathTiming == 'delay_24h_plus',
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(
                        newbornBathTiming: 'delay_24h_plus',
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Delay 12 Hours'),
                    selected: _plan.newbornBathTiming == 'delay_12h',
                    onSelected: (val) => setState(
                      () => _plan = _plan.copyWith(
                        newbornBathTiming: 'delay_12h',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildCard(
          surface,
          border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cesarean / Unplanned Scenarios',
                style: TextStyle(fontWeight: FontWeight.bold, color: text),
              ),
              const SizedBox(height: 6),
              Text(
                'If a cesarean becomes medically necessary, these preferences help maintain family bonding.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Support Person in Operating Room'),
                value: _plan.partnerInOperatingRoom,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(partnerInOperatingRoom: val),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Clear or Lowered Drape to See Delivery'),
                value: _plan.clearOrLoweredDrape,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(clearOrLoweredDrape: val),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Skin-to-Skin in the OR if Stable'),
                value: _plan.skinToSkinInOrIfStable,
                onChanged: (val) => setState(
                  () => _plan = _plan.copyWith(skinToSkinInOrIfStable: val),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          _wishesController,
          'Additional Special Wishes or Cultural/Religious Notes',
          Icons.notes_rounded,
          maxLines: 4,
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Helper Widgets
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: MatCareTheme.subtleTextColor(context),
          ),
        ),
      ],
    );
  }

  Widget _buildCard(Color surface, Color border, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
      ),
    );
  }

  Widget _buildBottomBar(Color surface, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: border)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSaving ? null : () => _savePlan(showToast: true),
                icon: _isSaving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check, size: 18),
                label: const Text('Save Plan'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _exportPdf,
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text('Print / PDF'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: MatCareTheme.primaryPink,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
