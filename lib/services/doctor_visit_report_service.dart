import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/fundal_height_reading.dart';
import '../models/maternal_health_data.dart';
import '../models/maternal_profile.dart';
import '../services/clerk_auth_service.dart';
import '../services/onboarding_storage.dart';
import '../utils/pregnancy_timeline.dart';

/// Aggregated data container for generating a 1-page prenatal clinic summary.
class DoctorVisitReportData {
  final MaternalProfile profile;
  final ClerkAuthUser? clerkUser;
  final PregnancyTimeline? timeline;
  final List<BloodPressureReading> bloodPressureHistory;
  final List<WeightReading> weightHistory;
  final List<FundalHeightReading> fundalHeightHistory;
  final List<SymptomLog> symptomHistory;
  final List<KickCounterLog> kickHistory;
  final List<MedicationItem> medications;
  final List<String> questionsForDoctor;
  final DateTime generatedAt;

  const DoctorVisitReportData({
    required this.profile,
    this.clerkUser,
    this.timeline,
    required this.bloodPressureHistory,
    required this.weightHistory,
    required this.fundalHeightHistory,
    required this.symptomHistory,
    required this.kickHistory,
    required this.medications,
    required this.questionsForDoctor,
    required this.generatedAt,
  });

  /// Check if any recent blood pressure reading exceeds the stage 2 / alert threshold (≥140/90).
  bool get hasElevatedBpAlert {
    return bloodPressureHistory.any((bp) => bp.systolic >= 140 || bp.diastolic >= 90);
  }
}

/// Service to load maternal vitals and compile a tidy 1-page PDF for doctor visits.
class DoctorVisitReportService {
  DoctorVisitReportService._();

  /// Loads all recent maternal records from local storage and profile.
  static Future<DoctorVisitReportData> loadReportData() async {
    final profile = await OnboardingStorage.loadProfileDraft();
    final timeline = pregnancyTimelineFor(profile);

    ClerkAuthUser? clerkUser;
    if (ClerkAuthService.isAvailable) {
      try {
        clerkUser = await ClerkAuthService().currentUser();
      } catch (_) {}
    }

    final bpList = await MaternalHealthStorage.getBloodPressureHistory();
    final weightList = await MaternalHealthStorage.getWeightHistory();
    final fundalList = await ClinicVisitDataStorage.getFundalHeightHistory();
    final symptomList = await MaternalHealthStorage.getSymptomHistory();
    final kickList = await MaternalHealthStorage.getKickHistory();
    final medications = await MaternalHealthStorage.getMedications();
    final questions = await ClinicVisitDataStorage.getDoctorQuestions();

    return DoctorVisitReportData(
      profile: profile,
      clerkUser: clerkUser,
      timeline: timeline,
      bloodPressureHistory: bpList,
      weightHistory: weightList,
      fundalHeightHistory: fundalList,
      symptomHistory: symptomList,
      kickHistory: kickList,
      medications: medications,
      questionsForDoctor: questions,
      generatedAt: DateTime.now(),
    );
  }

  /// Builds the 1-Page PDF Document.
  static Future<Uint8List> generatePdfBytes(DoctorVisitReportData data) async {
    final pdf = pw.Document(
      title: 'MatCare Doctor Visit Summary',
      author: 'MatCare Maternal Health',
    );

    final primaryPink = PdfColor.fromHex('#E91E63');
    final darkText = PdfColor.fromHex('#1A1A1A');
    final mutedText = PdfColor.fromHex('#666666');
    final alertRed = PdfColor.fromHex('#D32F2F');
    final successGreen = PdfColor.fromHex('#2E7D32');
    final cardBg = PdfColor.fromHex('#FBF6F8');
    final borderColor = PdfColor.fromHex('#E8D8E0');

    // Recent 30-day filters
    final cutoffDate = data.generatedAt.subtract(const Duration(days: 30));
    final recentBp = data.bloodPressureHistory
        .where((b) => b.recordedAt.isAfter(cutoffDate))
        .take(5)
        .toList();

    // Group symptoms
    final recentSymptoms = data.symptomHistory
        .where((s) => s.recordedAt.isAfter(cutoffDate))
        .toList();
    final Map<String, int> symptomCounts = {};
    for (final log in recentSymptoms) {
      for (final s in log.symptoms) {
        symptomCounts[s] = (symptomCounts[s] ?? 0) + 1;
      }
    }

    // Weight gain calculations
    final latestWeight = data.weightHistory.isNotEmpty ? data.weightHistory.first : null;
    final preWeight = data.profile.prePregnancyWeightKg;
    String netWeightGain = 'N/A';
    if (latestWeight != null && preWeight != null && preWeight > 0) {
      final latestKg = latestWeight.unit.toLowerCase().contains('lb')
          ? latestWeight.value * 0.45359237
          : latestWeight.value;
      final diff = latestKg - preWeight;
      netWeightGain = '${diff >= 0 ? "+" : ""}${diff.toStringAsFixed(1)} kg';
    }

    // Gestational age string
    final gestAgeStr = data.timeline != null
        ? 'Week ${data.timeline!.week}, Day ${data.timeline!.day}'
        : (data.profile.pregnancyWeekNumber != null
            ? 'Week ${data.profile.pregnancyWeekNumber}'
            : 'Unspecified');

    final eddStr = data.profile.dueDate != null
        ? DateFormat('d MMM yyyy').format(data.profile.dueDate!)
        : 'Not set';

    final patientName = data.profile.userName?.trim().isNotEmpty == true
        ? data.profile.userName!.trim()
        : (data.clerkUser?.name?.trim().isNotEmpty == true
            ? data.clerkUser!.name!.trim()
            : (data.clerkUser != null
                ? '${data.clerkUser!.firstName ?? ''} ${data.clerkUser!.lastName ?? ''}'.trim()
                : 'Expectant Mother'));

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(22),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ── Header Banner ───────────────────────────────────────────────
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        children: [
                          pw.Text(
                            'MatCare ',
                            style: pw.TextStyle(
                              color: primaryPink,
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'Maternal Health Record',
                            style: pw.TextStyle(
                              color: darkText,
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'PRENATAL CLINIC VISIT SUMMARY',
                        style: pw.TextStyle(
                          color: mutedText,
                          fontSize: 8.5,
                          letterSpacing: 1.2,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Report Date: ${DateFormat('d MMM yyyy').format(data.generatedAt)}',
                        style: pw.TextStyle(fontSize: 8.5, color: darkText, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'Confidential Clinical Document • 1 Page Summary',
                        style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Divider(color: primaryPink, thickness: 1.5),
              pw.SizedBox(height: 6),

              // ── Patient & Pregnancy Demographics ────────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: pw.BoxDecoration(
                  color: cardBg,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  border: pw.Border.all(color: borderColor),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            patientName,
                            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: darkText),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Gestational Age: $gestAgeStr',
                            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: primaryPink),
                          ),
                          pw.Text(
                            'Estimated Due Date (EDD): $eddStr',
                            style: pw.TextStyle(fontSize: 8.5, color: darkText),
                          ),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Blood Type: ${data.profile.bloodType?.display ?? "Not specified"}',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: (data.profile.bloodType == BloodType.aNegative ||
                                      data.profile.bloodType == BloodType.bNegative ||
                                      data.profile.bloodType == BloodType.abNegative ||
                                      data.profile.bloodType == BloodType.oNegative)
                                  ? alertRed
                                  : darkText,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Pre-existing: ${data.profile.conditions.isEmpty ? "None reported" : data.profile.conditions.map((c) => c.display).join(", ")}',
                            style: pw.TextStyle(fontSize: 8, color: darkText),
                          ),
                          pw.Text(
                            'Allergies: ${data.profile.allergiesText?.trim().isNotEmpty == true ? data.profile.allergiesText : "None reported"}',
                            style: pw.TextStyle(fontSize: 8, color: darkText),
                          ),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Emergency Contact:',
                            style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: darkText),
                          ),
                          pw.Text(
                            data.profile.emergencyContactName ?? 'Not specified',
                            style: pw.TextStyle(fontSize: 8, color: darkText),
                          ),
                          pw.Text(
                            data.profile.emergencyContactPhone ?? 'No phone added',
                            style: pw.TextStyle(fontSize: 8, color: mutedText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (data.hasElevatedBpAlert) ...[
                pw.SizedBox(height: 6),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#FFEBEE'),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                    border: pw.Border.all(color: alertRed),
                  ),
                  child: pw.Row(
                    children: [
                      pw.Text('⚠️ ', style: const pw.TextStyle(fontSize: 10)),
                      pw.Expanded(
                        child: pw.Text(
                          'CLINICAL ALERT: One or more recorded Blood Pressure readings meet or exceed 140/90 mmHg. Evaluate for gestational hypertension or preeclampsia.',
                          style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: alertRed),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              pw.SizedBox(height: 8),

              // ── Two Column Vitals & Physical Exam Section ────────────────────
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left: Blood Pressure Log
                  pw.Expanded(
                    flex: 5,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'BLOOD PRESSURE TRENDS (PAST 30 DAYS)',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: primaryPink),
                        ),
                        pw.SizedBox(height: 3),
                        if (recentBp.isEmpty)
                          pw.Text('No BP readings recorded in the past 30 days.', style: pw.TextStyle(fontSize: 8, color: mutedText))
                        else
                          pw.Table(
                            border: pw.TableBorder.all(color: borderColor, width: 0.5),
                            children: [
                              pw.TableRow(
                                decoration: pw.BoxDecoration(color: cardBg),
                                children: [
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.all(3),
                                    child: pw.Text('Date', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                                  ),
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.all(3),
                                    child: pw.Text('Reading (mmHg)', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                                  ),
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.all(3),
                                    child: pw.Text('Classification', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                                  ),
                                ],
                              ),
                              ...recentBp.map((bp) {
                                final isAlert = bp.systolic >= 140 || bp.diastolic >= 90;
                                final isElevated = bp.systolic >= 120 || bp.diastolic >= 80;
                                final category = isAlert
                                    ? 'Stage 2 / Alert'
                                    : (isElevated ? 'Elevated' : 'Normal');
                                final catColor = isAlert ? alertRed : (isElevated ? primaryPink : successGreen);

                                return pw.TableRow(
                                  children: [
                                    pw.Padding(
                                      padding: const pw.EdgeInsets.all(3),
                                      child: pw.Text(DateFormat('d MMM, HH:mm').format(bp.recordedAt), style: const pw.TextStyle(fontSize: 7.5)),
                                    ),
                                    pw.Padding(
                                      padding: const pw.EdgeInsets.all(3),
                                      child: pw.Text(bp.display, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: catColor)),
                                    ),
                                    pw.Padding(
                                      padding: const pw.EdgeInsets.all(3),
                                      child: pw.Text(category, style: pw.TextStyle(fontSize: 7.5, color: catColor)),
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ),
                      ],
                    ),
                  ),

                  pw.SizedBox(width: 14),

                  // Right: Weight, Fundal Height & Fetal Movement
                  pw.Expanded(
                    flex: 5,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'WEIGHT & FUNDAL MEASUREMENTS',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: primaryPink),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Container(
                          padding: const pw.EdgeInsets.all(6),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: borderColor, width: 0.5),
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text('Pre-Pregnancy Weight:', style: const pw.TextStyle(fontSize: 7.5)),
                                  pw.Text(preWeight != null ? '${preWeight.toStringAsFixed(1)} kg' : 'Not recorded', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                                ],
                              ),
                              pw.SizedBox(height: 2),
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text('Current Logged Weight:', style: const pw.TextStyle(fontSize: 7.5)),
                                  pw.Text(latestWeight?.display ?? 'Not recorded', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                                ],
                              ),
                              pw.SizedBox(height: 2),
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text('Net Pregnancy Weight Gain:', style: const pw.TextStyle(fontSize: 7.5)),
                                  pw.Text(netWeightGain, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: primaryPink)),
                                ],
                              ),
                              pw.SizedBox(height: 2),
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text('Latest Fundal Height:', style: const pw.TextStyle(fontSize: 7.5)),
                                  pw.Text(
                                    data.fundalHeightHistory.isNotEmpty ? data.fundalHeightHistory.first.display : 'Not recorded yet',
                                    style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: successGreen),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'FETAL MOVEMENT SESSIONS',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: primaryPink),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          data.kickHistory.isEmpty
                              ? 'No kick count sessions logged recently.'
                              : '${data.kickHistory.length} kick counting sessions recorded. Latest: ${data.kickHistory.first.count} kicks in ${data.kickHistory.first.durationSeconds != null ? (data.kickHistory.first.durationSeconds! ~/ 60) : '?'} min on ${DateFormat("d MMM").format(data.kickHistory.first.recordedAt)}.',
                          style: pw.TextStyle(fontSize: 7.5, color: darkText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 8),

              // ── Symptoms & Medications Row ──────────────────────────────────
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Reported Symptoms
                  pw.Expanded(
                    flex: 5,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'RECENT REPORTED SYMPTOMS (PAST 30 DAYS)',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: primaryPink),
                        ),
                        pw.SizedBox(height: 3),
                        if (symptomCounts.isEmpty)
                          pw.Text('No symptoms logged in the past 30 days.', style: pw.TextStyle(fontSize: 7.5, color: mutedText))
                        else
                          pw.Wrap(
                            spacing: 4,
                            runSpacing: 3,
                            children: symptomCounts.entries.map((entry) {
                              return pw.Container(
                                padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                decoration: pw.BoxDecoration(
                                  color: cardBg,
                                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
                                  border: pw.Border.all(color: borderColor, width: 0.5),
                                ),
                                child: pw.Text(
                                  '${entry.key} (${entry.value}x)',
                                  style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: darkText),
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),

                  pw.SizedBox(width: 14),

                  // Medications & Prenatals
                  pw.Expanded(
                    flex: 5,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'CURRENT MEDICATIONS & SUPPLEMENTS',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: primaryPink),
                        ),
                        pw.SizedBox(height: 3),
                        if (data.medications.isEmpty)
                          pw.Text('No ongoing prescription medications or vitamins entered.', style: pw.TextStyle(fontSize: 7.5, color: mutedText))
                        else
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: data.medications.take(3).map((med) {
                              return pw.Text(
                                '• ${med.name}${med.dose.trim().isNotEmpty ? " (${med.dose})" : ""}${med.schedule.trim().isNotEmpty ? " - ${med.schedule}" : ""}',
                                style: pw.TextStyle(fontSize: 7.5, color: darkText),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 8),

              // ── Questions for Clinician & Clinical Notes Space ──────────────
              pw.Text(
                'PATIENT QUESTIONS FOR TODAY’S CHECKUP',
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: primaryPink),
              ),
              pw.SizedBox(height: 3),
              if (data.questionsForDoctor.isEmpty)
                pw.Text('No specific questions listed.', style: pw.TextStyle(fontSize: 7.5, color: mutedText))
              else
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: data.questionsForDoctor.take(4).map((q) {
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('[  ] ', style: const pw.TextStyle(fontSize: 7.5)),
                          pw.Expanded(
                            child: pw.Text(q, style: pw.TextStyle(fontSize: 7.5, color: darkText)),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),

              pw.SizedBox(height: 8),

              // Clinician Notes Box (Lined space to write on printout)
              pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderColor, width: 0.8),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'CLINICIAN NOTES, RECOMMENDATIONS & ORDERS DURING VISIT:',
                      style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: mutedText),
                    ),
                    pw.SizedBox(height: 14),
                    pw.Divider(color: borderColor, thickness: 0.5),
                    pw.SizedBox(height: 14),
                    pw.Divider(color: borderColor, thickness: 0.5),
                    pw.SizedBox(height: 14),
                    pw.Divider(color: borderColor, thickness: 0.5),
                  ],
                ),
              ),

              pw.Spacer(),

              // ── Footer Disclaimer ───────────────────────────────────────────
              pw.Divider(color: borderColor, thickness: 0.5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'DISCLAIMER: Prepared by MatCare from patient-recorded observations to support clinical consultations. Not an automated diagnosis.',
                    style: pw.TextStyle(fontSize: 6.5, color: mutedText),
                  ),
                  pw.Text(
                    'Page 1 of 1',
                    style: pw.TextStyle(fontSize: 6.5, color: mutedText, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Launch the system print / share / preview sheet.
  static Future<void> printOrShareReport(DoctorVisitReportData data) async {
    final pdfBytes = await generatePdfBytes(data);
    await Printing.layoutPdf(
      name: 'MatCare_Clinic_Summary_${DateFormat("yyyyMMdd").format(data.generatedAt)}.pdf',
      onLayout: (PdfPageFormat format) async => pdfBytes,
    );
  }

  /// Directly share the PDF via system share sheet (e.g. WhatsApp, Email, Files).
  static Future<void> shareReportPdf(DoctorVisitReportData data) async {
    final pdfBytes = await generatePdfBytes(data);
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'MatCare_Clinic_Summary_${DateFormat("yyyyMMdd").format(data.generatedAt)}.pdf',
    );
  }
}
