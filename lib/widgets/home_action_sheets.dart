import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_theme.dart';
import '../models/maternal_profile.dart';
import '../models/maternal_health_data.dart';
import '../services/secure_local_preferences.dart';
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

  // ──────────────────────────── Notifications ──────────────────────────────

  static void showNotificationsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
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
                    color: MatCareTheme.borderColor(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Notifications',
                style: MatCareTheme.headlineWhite(fontSize: 20)
                    .copyWith(color: MatCareTheme.textColor(context)),
              ),
              const SizedBox(height: 24),
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 38,
                      color: MatCareTheme.mutedColor(context),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No in-app notification history yet.',
                      style: MatCareTheme.tileLabel.copyWith(
                        color: MatCareTheme.textColor(context),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'This screen does not show whether a device notification was delivered.',
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
    final systolicCtrl = TextEditingController();
    final diastolicCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SingleChildScrollView(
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
                    color: MatCareTheme.borderColor(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Record Blood Pressure',
                style: MatCareTheme.headlineWhite(fontSize: 20)
                    .copyWith(color: MatCareTheme.textColor(context)),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter the values shown by your monitor. Ask your midwife or OB-GYN how to interpret them.',
                style: MatCareTheme.captionText.copyWith(
                  color: MatCareTheme.mutedColor(context),
                ),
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
                  final sys = int.tryParse(systolicCtrl.text.trim());
                  final dia = int.tryParse(diastolicCtrl.text.trim());
                  if (sys == null || dia == null || sys <= 0 || dia <= 0) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Enter both measured blood pressure values.',
                        ),
                      ),
                    );
                    return;
                  }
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
    ).whenComplete(() {
      systolicCtrl.dispose();
      diastolicCtrl.dispose();
    });
  }

  // ──────────────────────────── Weight Logger ──────────────────────────────

  static void showWeightLogger({
    required BuildContext context,
    required ValueChanged<WeightReading> onSaved,
  }) {
    final weightCtrl = TextEditingController();
    String unit = 'kg';

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return SingleChildScrollView(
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
                        color: MatCareTheme.borderColor(context),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Update Weight',
                    style: MatCareTheme.headlineWhite(fontSize: 20)
                        .copyWith(color: MatCareTheme.textColor(context)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Record a measurement to discuss with your healthcare professional.',
                    style: MatCareTheme.captionText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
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
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+\.?\d{0,1}'),
                            ),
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
                      final val = double.tryParse(weightCtrl.text.trim());
                      if (val == null || !val.isFinite || val <= 0) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Enter your measured weight.'),
                          ),
                        );
                        return;
                      }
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
          },
        );
      },
    ).whenComplete(weightCtrl.dispose);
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
      backgroundColor: MatCareTheme.pageColor(context),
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
                      color: MatCareTheme.borderColor(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'How are you feeling today?',
                  style: MatCareTheme.headlineWhite(fontSize: 20)
                      .copyWith(color: MatCareTheme.textColor(context)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Maternal emotional wellbeing is just as essential as physical health.',
                  style: MatCareTheme.captionText.copyWith(
                    color: MatCareTheme.mutedColor(context),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: moods.map((m) {
                    return ActionChip(
                      backgroundColor: MatCareTheme.secondarySurfaceColor(
                        context,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: MatCareTheme.borderColor(context),
                        ),
                      ),
                      label: Text(
                        m,
                        style: TextStyle(
                          color: MatCareTheme.textColor(context),
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () {
                        final entry = MoodReading(
                          mood: m,
                          recordedAt: DateTime.now(),
                        );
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
      backgroundColor: MatCareTheme.pageColor(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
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
                          color: MatCareTheme.borderColor(context),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Log Symptoms Today',
                      style: MatCareTheme.headlineWhite(fontSize: 20)
                          .copyWith(color: MatCareTheme.textColor(context)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Track what your body is experiencing. If any symptom is severe or acute, consult your care provider.',
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: available.map((s) {
                        final isSel = selected.contains(s);
                        return FilterChip(
                          selected: isSel,
                          backgroundColor: MatCareTheme.secondarySurfaceColor(
                            context,
                          ),
                          selectedColor: MatCareTheme.primaryPink,
                          checkmarkColor: MatCareTheme.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSel
                                  ? MatCareTheme.primaryPink
                                  : MatCareTheme.borderColor(context),
                            ),
                          ),
                          label: Text(
                            s,
                            style: TextStyle(
                              color: isSel
                                  ? MatCareTheme.onAccentColor(context)
                                  : MatCareTheme.textColor(context),
                              fontSize: 13,
                            ),
                          ),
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
          },
        );
      },
    );
  }

  // ──────────────────────────── Care Toolkit Modals ──────────────────────────────

  /// Builds a human-readable text payload for the health summary QR code.
  static String buildHealthSummaryQrPayload(MaternalProfile profile) {
    final lines = <String>['MatCare Health Summary'];

    final name = profile.userName?.trim();
    lines.add('Name: ${name?.isNotEmpty == true ? name : 'Not provided'}');
    lines.add('Blood type: ${profile.bloodType?.display ?? 'Not provided'}');
    lines.add(
      'Pregnancy week: ${profile.pregnancyWeekNumber == null ? 'Not provided' : 'Week ${profile.pregnancyWeekNumber}'}',
    );

    if (profile.dueDate != null) {
      lines.add(
        'Due date: ${DateFormat('yyyy-MM-dd').format(profile.dueDate!)}',
      );
    }

    final allergies = profile.allergiesText?.trim();
    if (allergies != null) {
      lines.add(
        'Allergies: ${allergies.isEmpty ? 'None reported' : allergies}',
      );
    }

    final conditionLabels = profile.conditions
        .where((c) => c != PreExistingCondition.none)
        .map((c) => c.display)
        .toList();
    final otherCondition = profile.otherConditionDetail?.trim();
    if (otherCondition != null && otherCondition.isNotEmpty) {
      conditionLabels.add(otherCondition);
    }
    if (conditionLabels.isNotEmpty) {
      lines.add('Conditions: ${conditionLabels.join(', ')}');
    }

    final contactName = profile.emergencyContactName?.trim();
    final contactPhone = profile.emergencyContactPhone?.trim();
    final contactRelation = profile.emergencyContactRelationship?.trim();
    if (contactName?.isNotEmpty == true || contactPhone?.isNotEmpty == true) {
      final parts = <String>[
        if (contactName?.isNotEmpty == true) contactName!,
        if (contactRelation?.isNotEmpty == true) '($contactRelation)',
        if (contactPhone?.isNotEmpty == true) contactPhone!,
      ];
      lines.add('Emergency contact: ${parts.join(' ')}');
    } else {
      lines.add('Emergency contact: Not set');
    }

    return lines.join('\n');
  }

  /// Shows a local-only health summary with a scannable QR code.
  static void showHealthIdModal({
    required BuildContext context,
    required MaternalProfile profile,
  }) {
    final qrPayload = buildHealthSummaryQrPayload(profile);
    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: MatCareTheme.borderColor(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'My health summary',
                style: MatCareTheme.headlineWhite(fontSize: 20)
                    .copyWith(color: MatCareTheme.textColor(context)),
              ),
              const SizedBox(height: 6),
              Text(
                'Scan this QR code to view your saved health summary. Stored on your device only — not an official medical ID.',
                style: MatCareTheme.captionText.copyWith(
                  color: MatCareTheme.mutedColor(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: MatCareTheme.secondarySurfaceColor(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: MatCareTheme.primaryPink.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: MatCareTheme.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: QrImageView(
                        data: qrPayload,
                        version: QrVersions.auto,
                        size: 168,
                        backgroundColor: MatCareTheme.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Color(0xFF1D0714),
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Color(0xFF1D0714),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      profile.userName?.trim().isNotEmpty == true
                          ? profile.userName!.trim()
                          : 'Name not added',
                      style: TextStyle(
                        color: MatCareTheme.textColor(context),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Divider(
                      color: MatCareTheme.borderColor(context),
                      height: 24,
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _idPill(
                          context,
                          'Blood type',
                          profile.bloodType?.display ?? 'Not provided',
                        ),
                        _idPill(
                          context,
                          'Pregnancy week',
                          profile.pregnancyWeekNumber == null
                              ? 'Not provided'
                              : 'Week ${profile.pregnancyWeekNumber}',
                        ),
                        _idPill(
                          context,
                          'Emergency contact',
                          profile.emergencyContactName?.trim().isNotEmpty ==
                                  true
                              ? profile.emergencyContactName!.trim()
                              : 'Not set',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Close',
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows Birth Preparation Checklist.
  static Future<void> showBirthChecklistModal(BuildContext context) async {
    const storageKey = 'matcare_birth_checklist';
    final prefs = await SecureLocalPreferences.getInstance();
    final saved =
        (await prefs.getStringList(storageKey))?.toSet() ??
        <String>{
          'Maternity documentation & ID',
          'Comfortable labor clothing & robes',
        };
    if (!context.mounted) return;
    final items = [
      {
        'title': 'Maternity documentation & ID',
        'checked': saved.contains('Maternity documentation & ID'),
      },
      {
        'title': 'Comfortable labor clothing & robes',
        'checked': saved.contains('Comfortable labor clothing & robes'),
      },
      {
        'title': 'Newborn onesies, blankets & booties',
        'checked': saved.contains('Newborn onesies, blankets & booties'),
      },
      {
        'title': 'Postpartum maternity pads & nursing bras',
        'checked': saved.contains('Postpartum maternity pads & nursing bras'),
      },
      {
        'title': 'Baby car seat installed for hospital discharge',
        'checked': saved.contains(
          'Baby car seat installed for hospital discharge',
        ),
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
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
                        color: MatCareTheme.borderColor(context),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Birth Preparation Checklist',
                    style: MatCareTheme.headlineWhite(fontSize: 20)
                        .copyWith(color: MatCareTheme.textColor(context)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Optional items you may want to prepare for a hospital visit.',
                    style: MatCareTheme.captionText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ...items.map((it) {
                    final checked = it['checked'] as bool;
                    return CheckboxListTile(
                      value: checked,
                      activeColor: MatCareTheme.primaryPink,
                      checkColor: MatCareTheme.onAccentColor(context),
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        it['title'] as String,
                        style: TextStyle(
                          color: MatCareTheme.textColor(context),
                          fontSize: 14,
                          decoration: checked
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      onChanged: (val) async {
                        setState(() {
                          it['checked'] = val ?? false;
                          if (val == true) {
                            saved.add(it['title'] as String);
                          } else {
                            saved.remove(it['title']);
                          }
                        });
                        await prefs.setStringList(storageKey, saved.toList());
                      },
                    );
                  }),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Done',
                    onTap: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ──────────────────────────── Care Tip Reader ──────────────────────────────

  static void showAppointmentScheduler({
    required BuildContext context,
    required ValueChanged<AppointmentItem> onSaved,
  }) {
    final titleCtrl = TextEditingController();
    final providerCtrl = TextEditingController();
    final facilityCtrl = TextEditingController();
    final today = DateTime.now();
    DateTime? selectedDate;

    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.pageColor(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            final fmt = DateFormat('EEE, d MMMM yyyy');
            return SingleChildScrollView(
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
                        color: MatCareTheme.borderColor(context),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Schedule Next Appointment',
                    style: MatCareTheme.headlineWhite(fontSize: 20)
                        .copyWith(color: MatCareTheme.textColor(context)),
                  ),
                  const SizedBox(height: 16),
                  FormInput(
                    label: 'Appointment Title',
                    hint: 'e.g. Antenatal checkup',
                    controller: titleCtrl,
                  ),
                  const SizedBox(height: 12),
                  FormInput(
                    label: 'Doctor / Midwife',
                    hint: 'e.g. Your doctor or midwife',
                    controller: providerCtrl,
                  ),
                  const SizedBox(height: 12),
                  FormInput(
                    label: 'Hospital / Clinic',
                    hint: 'e.g. Your clinic or hospital',
                    controller: facilityCtrl,
                  ),
                  const SizedBox(height: 12),
                  Text('APPOINTMENT DATE', style: MatCareTheme.fieldLabel),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: today,
                        firstDate: DateTime(today.year, today.month, today.day),
                        lastDate: today.add(const Duration(days: 300)),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: ColorScheme.fromSeed(
                              seedColor: MatCareTheme.primaryPink,
                              brightness: Theme.of(context).brightness,
                              surface: MatCareTheme.surfaceColor(context),
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null && context.mounted) {
                        setState(() {
                          selectedDate = picked;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: MatCareTheme.secondarySurfaceColor(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: MatCareTheme.borderColor(context),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              selectedDate == null
                                  ? 'Choose a date'
                                  : fmt.format(selectedDate!),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: MatCareTheme.textColor(context),
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.calendar_today_rounded,
                            color: MatCareTheme.accentBlush,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Save Appointment',
                    onTap: () {
                      final title = titleCtrl.text.trim();
                      final appointmentDate = selectedDate;
                      if (title.isEmpty || appointmentDate == null) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Enter an appointment title and choose its date.',
                            ),
                          ),
                        );
                        return;
                      }
                      final item = AppointmentItem(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: title,
                        provider: providerCtrl.text.trim(),
                        facility: facilityCtrl.text.trim(),
                        dateTime: DateTime(
                          appointmentDate.year,
                          appointmentDate.month,
                          appointmentDate.day,
                        ),
                      );
                      onSaved(item);
                      Navigator.of(ctx).pop();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      titleCtrl.dispose();
      providerCtrl.dispose();
      facilityCtrl.dispose();
    });
  }

  // ──────────────────────────── Helper Widgets ──────────────────────────────

  static Widget actionTile({
    required BuildContext context,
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
          color: MatCareTheme.secondarySurfaceColor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MatCareTheme.borderColor(context)),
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
                    style: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: MatCareTheme.captionText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: MatCareTheme.mutedColor(context),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  static Widget _idPill(BuildContext context, String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: MatCareTheme.mutedColor(context),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: MatCareTheme.textColor(context),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
