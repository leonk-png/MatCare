import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../models/maternal_profile.dart';
import '../models/maternal_health_data.dart';
import 'matcare_widgets.dart';

/// Interactive modal sheets for MatCare Home Screen actions.
class HomeActionSheets {
  HomeActionSheets._();

  // ──────────────────────────── Emergency SOS ──────────────────────────────

  /// Opens the dedicated emergency screen. This legacy entry point is kept so
  /// callers use the safe device-handoff implementation rather than a modal.
  static void showEmergencyConfirmation({
    required BuildContext context,
    required MaternalProfile profile,
    required VoidCallback onFindFacilities,
  }) => Navigator.of(context).pushNamed('/sos');

  /*
  static void _legacyEmergencyConfirmation({
    required BuildContext context,
    required MaternalProfile profile,
    required VoidCallback onFindFacilities,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final contactName = profile.emergencyContactName ?? 'Emergency Contact';
        final contactPhone = profile.emergencyContactPhone ?? '+254 712 345 678';
        final relationship = profile.emergencyContactRelationship ?? 'Partner';

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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

                // Alert Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: MatCareTheme.emergency.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        color: MatCareTheme.emergency,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Emergency Assistance',
                            style: MatCareTheme.headlineWhite(fontSize: 20),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Immediate healthcare support',
                            style: MatCareTheme.captionText,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: MatCareTheme.inputSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: MatCareTheme.emergency.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'If you are experiencing severe bleeding, unbearable abdominal pain, sudden vision changes, or difficulty breathing, please seek immediate emergency medical care.',
                    style: TextStyle(
                      color: MatCareTheme.white.withValues(alpha: 0.9),
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Option 1: Call Ambulance
                _actionTile(
                  icon: Icons.local_hospital_rounded,
                  iconColor: MatCareTheme.emergency,
                  title: 'Call Emergency Services (999 / 112)',
                  subtitle: 'National Emergency Response Line',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showCallingNotice(context, 'Calling 999 Emergency Services...');
                  },
                ),

                const SizedBox(height: 10),

                // Option 2: Call Saved Contact
                _actionTile(
                  icon: Icons.phone_rounded,
                  iconColor: MatCareTheme.primaryPink,
                  title: 'Call $contactName ($relationship)',
                  subtitle: contactPhone,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showCallingNotice(context, 'Calling $contactName at $contactPhone...');
                  },
                ),

                const SizedBox(height: 10),

                // Option 3: Find Nearest Maternity Hospital
                _actionTile(
                  icon: Icons.near_me_rounded,
                  iconColor: MatCareTheme.accentBlush,
                  title: 'Find Nearest 24/7 Maternity Hospital',
                  subtitle: 'Explore nearby clinics and emergency wards',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onFindFacilities();
                  },
                ),

                const SizedBox(height: 18),

                // Cancel Button
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      foregroundColor: MatCareTheme.secondaryText,
                    ),
                    child: const Text('Cancel and Return to Home'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static void _showCallingNotice(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.phone_in_talk, color: MatCareTheme.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: MatCareTheme.emergency,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  */

  // ──────────────────────────── Notifications ──────────────────────────────

  static void showNotificationsSheet(BuildContext context) {
    final notifications = [
      {
        'title': 'Antenatal Appointment Reminder',
        'desc': 'You have an antenatal consultation scheduled with Dr. Wangari.',
        'time': '2 hours ago',
        'isNew': true,
      },
      {
        'title': 'Week 24 Baby Development Update',
        'desc': 'Baby is now hearing voices and developing sleep cycles!',
        'time': '1 day ago',
        'isNew': true,
      },
      {
        'title': 'Hydration Check-in',
        'desc': 'Remember to sip 8-10 glasses of water throughout your day.',
        'time': '2 days ago',
        'isNew': false,
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Notifications', style: MatCareTheme.headlineWhite(fontSize: 20)),
                  Text('2 new', style: TextStyle(color: MatCareTheme.primaryPink, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 16),
              ...notifications.map((item) {
                final isNew = item['isNew'] as bool;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: MatCareTheme.inputSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isNew ? MatCareTheme.primaryPink.withValues(alpha: 0.5) : MatCareTheme.border,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isNew ? MatCareTheme.primaryPink.withValues(alpha: 0.2) : MatCareTheme.border.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.notifications_active_rounded,
                          size: 16,
                          color: isNew ? MatCareTheme.primaryPink : MatCareTheme.secondaryText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title'] as String,
                              style: const TextStyle(color: MatCareTheme.white, fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                            const SizedBox(height: 3),
                            Text(item['desc'] as String, style: MatCareTheme.captionText),
                            const SizedBox(height: 6),
                            Text(item['time'] as String, style: TextStyle(color: MatCareTheme.secondaryText.withValues(alpha: 0.7), fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────── Blood Pressure Logger ──────────────────────────────

  static void showBloodPressureLogger({
    required BuildContext context,
    required ValueChanged<BloodPressureReading> onSaved,
  }) {
    final systolicCtrl = TextEditingController(text: '120');
    final diastolicCtrl = TextEditingController(text: '80');

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const SizedBox(height: 18),
              Text('Record Blood Pressure', style: MatCareTheme.headlineWhite(fontSize: 20)),
              const SizedBox(height: 6),
              Text(
                'Healthy blood pressure is typically below 120/80 mmHg. Always consult your midwife or OB-GYN.',
                style: MatCareTheme.captionText,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FormInput(
                      label: 'Systolic (Top)',
                      hint: '120',
                      controller: systolicCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FormInput(
                      label: 'Diastolic (Bottom)',
                      hint: '80',
                      controller: diastolicCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Save Reading',
                onTap: () {
                  final sys = int.tryParse(systolicCtrl.text.trim()) ?? 120;
                  final dia = int.tryParse(diastolicCtrl.text.trim()) ?? 80;
                  final reading = BloodPressureReading(
                    systolic: sys,
                    diastolic: dia,
                    recordedAt: DateTime.now(),
                  );
                  onSaved(reading);
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // ──────────────────────────── Weight Logger ──────────────────────────────

  static void showWeightLogger({
    required BuildContext context,
    required ValueChanged<WeightReading> onSaved,
  }) {
    final weightCtrl = TextEditingController(text: '65.0');
    String unit = 'kg';

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 18),
                Text('Update Weight', style: MatCareTheme.headlineWhite(fontSize: 20)),
                const SizedBox(height: 6),
                Text(
                  'Regular weight monitoring helps track healthy maternal and fetal progression.',
                  style: MatCareTheme.captionText,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: FormInput(
                        label: 'Current Weight ($unit)',
                        hint: '65.0',
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}')),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 1,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 20.0),
                        child: SegmentedUnitSelector(
                          options: const ['kg', 'lb'],
                          selectedIndex: unit == 'kg' ? 0 : 1,
                          onChanged: (i) {
                            setState(() {
                              unit = i == 0 ? 'kg' : 'lb';
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Save Weight',
                  onTap: () {
                    final val = double.tryParse(weightCtrl.text.trim()) ?? 65.0;
                    final reading = WeightReading(
                      value: val,
                      unit: unit,
                      recordedAt: DateTime.now(),
                    );
                    onSaved(reading);
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            ),
          );
        });
      },
    );
  }

  // ──────────────────────────── Mood Logger ──────────────────────────────

  static void showMoodLogger({
    required BuildContext context,
    required ValueChanged<MoodReading> onSaved,
  }) {
    final moods = [
      'Calm & joyful 🌸',
      'Energetic ☀️',
      'A bit tired 🥱',
      'Emotional 💭',
      'Anxious 🌧️',
      'Resting comfortably 🛋️',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 18),
                Text('How are you feeling today?', style: MatCareTheme.headlineWhite(fontSize: 20)),
                const SizedBox(height: 6),
                Text(
                  'Maternal emotional wellbeing is just as essential as physical health.',
                  style: MatCareTheme.captionText,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: moods.map((m) {
                    return ActionChip(
                      backgroundColor: MatCareTheme.inputSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: MatCareTheme.border),
                      ),
                      label: Text(m, style: const TextStyle(color: MatCareTheme.white, fontSize: 13)),
                      onPressed: () {
                        final entry = MoodReading(mood: m, recordedAt: DateTime.now());
                        onSaved(entry);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  // ──────────────────────────── Symptoms Logger ──────────────────────────────

  static void showSymptomsLogger({
    required BuildContext context,
    required ValueChanged<SymptomLog> onSaved,
  }) {
    final available = [
      'Mild fatigue',
      'Lower backache',
      'Swollen ankles',
      'Heartburn',
      'Morning nausea',
      'Round ligament pain',
      'None today',
    ];
    final selected = <String>{};

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  const SizedBox(height: 18),
                  Text('Log Symptoms Today', style: MatCareTheme.headlineWhite(fontSize: 20)),
                  const SizedBox(height: 6),
                  Text(
                    'Track what your body is experiencing. If any symptom is severe or acute, consult your care provider.',
                    style: MatCareTheme.captionText,
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: available.map((s) {
                      final isSel = selected.contains(s);
                      return FilterChip(
                        selected: isSel,
                        backgroundColor: MatCareTheme.inputSurface,
                        selectedColor: MatCareTheme.primaryPink,
                        checkmarkColor: MatCareTheme.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSel ? MatCareTheme.primaryPink : MatCareTheme.border,
                          ),
                        ),
                        label: Text(s, style: const TextStyle(color: MatCareTheme.white, fontSize: 13)),
                        onSelected: (val) {
                          setState(() {
                            if (s == 'None today') {
                              selected.clear();
                              if (val) selected.add(s);
                            } else {
                              selected.remove('None today');
                              if (val) {
                                selected.add(s);
                              } else {
                                selected.remove(s);
                              }
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Save Symptoms',
                    onTap: () {
                      final log = SymptomLog(
                        symptoms: selected.toList(),
                        recordedAt: DateTime.now(),
                      );
                      onSaved(log);
                      Navigator.of(ctx).pop();
                    },
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  // ──────────────────────────── Care Toolkit Modals ──────────────────────────────

  /// Shows My Health ID modal card with QR code.
  static void showHealthIdModal({
    required BuildContext context,
    required MaternalProfile profile,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
              const SizedBox(height: 18),
              Text('My Maternal Health ID', style: MatCareTheme.headlineWhite(fontSize: 20)),
              const SizedBox(height: 6),
              Text(
                'Show this to attending medical personnel in clinics or emergency care.',
                style: MatCareTheme.captionText,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: MatCareTheme.inputSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MatCareTheme.primaryPink.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    // QR Code Placeholder
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: MatCareTheme.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: const Icon(
                        Icons.qr_code_2_rounded,
                        size: 110,
                        color: Color(0xFF1D0714),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      profile.userName ?? 'Amara Osei-Bonsu',
                      style: const TextStyle(
                        color: MatCareTheme.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('Maternal ID: MC-2026-8841', style: MatCareTheme.captionText),
                    Divider(color: MatCareTheme.border, height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _idPill('Blood Type', profile.bloodType?.display ?? 'O+'),
                        _idPill('Gestational Age', 'Week ${profile.pregnancyWeekNumber ?? 24}'),
                        _idPill('Emergency Contact', profile.emergencyContactName ?? 'Saved'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(label: 'Close', onTap: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows Birth Preparation Checklist.
  static Future<void> showBirthChecklistModal(BuildContext context) async {
    const storageKey = 'matcare_birth_checklist';
    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    final saved = prefs.getStringList(storageKey)?.toSet() ?? <String>{
      'Maternity documentation & ID',
      'Comfortable labor clothing & robes',
    };
    final items = [
      {'title': 'Maternity documentation & ID', 'checked': saved.contains('Maternity documentation & ID')},
      {'title': 'Comfortable labor clothing & robes', 'checked': saved.contains('Comfortable labor clothing & robes')},
      {'title': 'Newborn onesies, blankets & booties', 'checked': saved.contains('Newborn onesies, blankets & booties')},
      {'title': 'Postpartum maternity pads & nursing bras', 'checked': saved.contains('Postpartum maternity pads & nursing bras')},
      {'title': 'Baby car seat installed for hospital discharge', 'checked': saved.contains('Baby car seat installed for hospital discharge')},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(builder: (context, setState) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 18),
                Text('Birth Preparation Checklist', style: MatCareTheme.headlineWhite(fontSize: 20)),
                const SizedBox(height: 6),
                Text(
                  'Recommended hospital bag essentials prepared by Week 34.',
                  style: MatCareTheme.captionText,
                ),
                const SizedBox(height: 18),
                ...items.map((it) {
                  final checked = it['checked'] as bool;
                  return CheckboxListTile(
                    value: checked,
                    activeColor: MatCareTheme.primaryPink,
                    checkColor: MatCareTheme.white,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      it['title'] as String,
                      style: TextStyle(
                        color: MatCareTheme.white,
                        fontSize: 14,
                        decoration: checked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        it['checked'] = val ?? false;
                        if (val == true) {
                          saved.add(it['title'] as String);
                        } else {
                          saved.remove(it['title']);
                        }
                      });
                      prefs.setStringList(storageKey, saved.toList());
                    },
                  );
                }),
                const SizedBox(height: 16),
                PrimaryButton(label: 'Done', onTap: () => Navigator.of(ctx).pop()),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ──────────────────────────── Care Tip Reader ──────────────────────────────

  static void showCareTipReader(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const SizedBox(height: 18),
              Text('Hydration & Maternal Circulation', style: MatCareTheme.headlineWhite(fontSize: 20)),
              const SizedBox(height: 6),
              Text('Evidence-Informed Care Guide', style: TextStyle(color: MatCareTheme.accentBlush, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Text(
                'During the second and third trimesters, your body produces approximately 45% more blood volume to nourish your placenta and growing baby.\n\n'
                'Drinking 8 to 10 glasses (around 2.3 liters) of water daily helps:\n'
                '• Prevent amniotic fluid depletion\n'
                '• Reduce maternal urinary tract infections (UTIs)\n'
                '• Ease digestion and minimize pregnancy constipation\n'
                '• Lessen sudden leg cramps and fatigue\n\n'
                'Tip: Keep a reusable bottle near you and sip gradually rather than drinking large quantities all at once.',
                style: const TextStyle(color: MatCareTheme.white, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: MatCareTheme.inputSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 16, color: MatCareTheme.secondaryText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Educational guide only. Not a substitute for formal medical assessment.',
                        style: MatCareTheme.captionText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Understood', onTap: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────── Appointment Scheduler ──────────────────────────────

  static void showAppointmentScheduler({
    required BuildContext context,
    required ValueChanged<AppointmentItem> onSaved,
  }) {
    final titleCtrl = TextEditingController(text: 'Antenatal Checkup');
    final providerCtrl = TextEditingController(text: 'Dr. Wangari Maathai');
    final facilityCtrl = TextEditingController(text: 'Pumwani Maternity Hospital');
    DateTime selectedDate = DateTime.now().add(const Duration(days: 3));

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setState) {
          final fmt = DateFormat('EEE, d MMMM yyyy • 10:30 AM');
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 18),
                Text('Schedule Next Appointment', style: MatCareTheme.headlineWhite(fontSize: 20)),
                const SizedBox(height: 16),
                FormInput(
                  label: 'Appointment Title',
                  hint: 'e.g. Antenatal checkup',
                  controller: titleCtrl,
                ),
                const SizedBox(height: 12),
                FormInput(
                  label: 'Doctor / Midwife',
                  hint: 'e.g. Dr. Wangari',
                  controller: providerCtrl,
                ),
                const SizedBox(height: 12),
                FormInput(
                  label: 'Hospital / Clinic',
                  hint: 'e.g. Pumwani Maternity Hospital',
                  controller: facilityCtrl,
                ),
                const SizedBox(height: 12),
                Text('APPOINTMENT DATE & TIME', style: MatCareTheme.fieldLabel),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 300)),
                      builder: (context, child) => Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.fromSeed(
                            seedColor: MatCareTheme.primaryPink,
                            brightness: Theme.of(context).brightness,
                            surface: MatCareTheme.cardSurface,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedDate = picked;
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: MatCareTheme.inputSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MatCareTheme.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(fmt.format(selectedDate), style: const TextStyle(color: MatCareTheme.white, fontSize: 14)),
                        const Icon(Icons.calendar_today_rounded, color: MatCareTheme.accentBlush, size: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Save Appointment',
                  onTap: () {
                    final item = AppointmentItem(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      title: titleCtrl.text.trim(),
                      provider: providerCtrl.text.trim(),
                      facility: facilityCtrl.text.trim(),
                      dateTime: selectedDate,
                    );
                    onSaved(item);
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            ),
          );
        });
      },
    );
  }

  // ──────────────────────────── Helper Widgets ──────────────────────────────

  static Widget actionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: MatCareTheme.inputSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MatCareTheme.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: MatCareTheme.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: MatCareTheme.captionText),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: MatCareTheme.secondaryText, size: 18),
          ],
        ),
      ),
    );
  }

  static Widget _idPill(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: MatCareTheme.secondaryText, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(color: MatCareTheme.white, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}
