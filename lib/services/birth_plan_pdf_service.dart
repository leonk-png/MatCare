import 'dart:typed_data';

import 'package:flutter/material.dart' show BuildContext;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/birth_plan_model.dart';

/// Generates a professional, clinical-friendly printable Birth Plan PDF for the hospital bag.
class BirthPlanPdfService {
  BirthPlanPdfService._();

  static const PdfColor primaryPink = PdfColor.fromInt(0xFFC2185B);
  static const PdfColor darkHeader = PdfColor.fromInt(0xFF1E293B);
  static const PdfColor darkText = PdfColor.fromInt(0xFF334155);
  static const PdfColor mutedText = PdfColor.fromInt(0xFF64748B);
  static const PdfColor lightBg = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor softPinkBg = PdfColor.fromInt(0xFFFDF2F8);
  static const PdfColor borderColor = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor accentGreen = PdfColor.fromInt(0xFF0D9488);

  /// Builds the printable PDF document bytes.
  static Future<Uint8List> generatePdfBytes(BirthPlan plan) async {
    final pdf = pw.Document(
      title: 'MatCare Birth Preferences - ${plan.motherName.isEmpty ? "Patient" : plan.motherName}',
      author: 'MatCare Maternal Health',
    );

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(24),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(plan),
              pw.SizedBox(height: 10),

              // Patient & Clinical Banner
              _buildPatientBar(plan),
              pw.SizedBox(height: 10),

              // Collaborative Disclaimer
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: pw.BoxDecoration(
                  color: softPinkBg,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  border: pw.Border.all(color: primaryPink, width: 0.5),
                ),
                child: pw.Text(
                  'To our Care Team: We recognize that childbirth is unpredictable. If medical circumstances arise requiring changes for the health or safety of mother or baby, please discuss options with us before proceeding.',
                  style: pw.TextStyle(
                    fontSize: 7.5,
                    fontStyle: pw.FontStyle.italic,
                    color: primaryPink,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),

              // 2-Column Core Sections
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left Column: Labor, Environment & Pain
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildSectionBox(
                          title: '1. LABOR & ENVIRONMENT',
                          items: [
                            'Setting: ${BirthPlanLabels.birthSetting(plan.birthSetting)}',
                            'Atmosphere: ${plan.atmospherePreferences.map(BirthPlanLabels.atmosphere).join(", ")}',
                            'Mobility: ${plan.mobilityPreferences.map(BirthPlanLabels.mobility).join(", ")}',
                            'Fetal Monitoring: ${BirthPlanLabels.fetalMonitoring(plan.fetalMonitoring)}',
                            'Students / Observers: ${plan.allowStudentObservers ? "Welcome with consent" : "Decline observers"}',
                            'Photos / Video: ${plan.photographyAllowed ? "Permitted (with staff guidance)" : "No photography"}',
                          ],
                        ),
                        pw.SizedBox(height: 8),
                        _buildSectionBox(
                          title: '2. PAIN RELIEF & COMFORT',
                          items: [
                            'Philosophy: ${BirthPlanLabels.painPhilosophy(plan.painPhilosophy)}',
                            'Non-Medical Support: ${plan.comfortTechniques.map(BirthPlanLabels.comfort).join(", ")}',
                            'Medical Options: ${plan.medicalPainRelief.map(BirthPlanLabels.medicalPain).join(", ")}',
                          ],
                        ),
                        pw.SizedBox(height: 8),
                        _buildSectionBox(
                          title: '3. DELIVERY & PUSHING',
                          items: [
                            'Positions: ${plan.pushingPositions.map(BirthPlanLabels.pushingPosition).join(", ")}',
                            'Pushing Style: ${plan.pushingStyle == "spontaneous" ? "Spontaneous / Instinctive" : "Coached / Directed"}',
                            'Perineal Support: ${plan.perinealSupport ? "Warm compresses & perineal massage requested" : "Standard care"}',
                            'Episiotomy: ${plan.episiotomyPreference == "avoid_unless_emergency" ? "Avoid unless true fetal/maternal emergency" : "Physician discretion"}',
                            if (plan.mirrorForCrowning) 'Crowning: Mirror requested to view birth',
                            if (plan.touchHeadCrowning) "Crowning: Would like to touch baby's head as crowning",
                            'Cord Clamping: ${BirthPlanLabels.cordClamping(plan.cordClamping)}',
                            'Cord Cutting: ${BirthPlanLabels.cordCutBy(plan.cordCutBy)}',
                          ],
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(width: 14),

                  // Right Column: Newborn & Cesarean
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildSectionBox(
                          title: '4. NEWBORN IMMEDIATE CARE ("GOLDEN HOUR")',
                          items: [
                            'Skin-to-Skin: ${plan.immediateSkinToSkin ? "Immediate, undisturbed golden hour on mother's chest" : "Standard care"}',
                            'First Feeding: ${BirthPlanLabels.firstFeeding(plan.firstFeedingChoice)}',
                            'Vitamin K: ${BirthPlanLabels.procedurePreference(plan.vitaminKPreference)}',
                            'Eye Ointment: ${BirthPlanLabels.procedurePreference(plan.eyeOintmentPreference)}',
                            'Hepatitis B Vaccine: ${BirthPlanLabels.procedurePreference(plan.hepBPreference)}',
                            'Newborn Bath: ${BirthPlanLabels.procedurePreference(plan.newbornBathTiming)}',
                            'Rooming-In: ${plan.roomingIn247 ? "24/7 Rooming-in requested" : "Nursery care when resting"}',
                            if (plan.noPacifiersOrFormulaWithoutConsent)
                              'Nutrition Guard: No artificial nipples, pacifiers, or formula supplements without prior parental consultation',
                          ],
                        ),
                        pw.SizedBox(height: 8),
                        _buildSectionBox(
                          title: '5. CESAREAN / UNPLANNED SCENARIOS',
                          items: [
                            'Support in OR: ${plan.partnerInOperatingRoom ? "Partner/support person present in OR at all times" : "Standard"}',
                            'Viewing Birth: ${plan.clearOrLoweredDrape ? "Clear / lowered drape to view baby delivery" : "Standard drape"}',
                            'OR Skin-to-Skin: ${plan.skinToSkinInOrIfStable ? "Skin-to-skin in OR if mother & baby stable" : "Standard recovery room"}',
                            'Surgical Style: ${plan.gentleCesareanTechniques ? "Gentle cesarean, hands free, slow birth" : "Standard"}',
                          ],
                        ),
                        if (plan.specialWishes.trim().isNotEmpty) ...[
                          pw.SizedBox(height: 8),
                          _buildSectionBox(
                            title: '6. SPECIAL WISHES & CONSIDERATIONS',
                            items: [plan.specialWishes.trim()],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // Signatures & Footer
              pw.Container(
                padding: const pw.EdgeInsets.only(top: 8),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: borderColor, width: 0.8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Mother: ___________________________',
                      style: pw.TextStyle(fontSize: 8, color: darkText),
                    ),
                    pw.Text(
                      'Partner/Support: ___________________________',
                      style: pw.TextStyle(fontSize: 8, color: darkText),
                    ),
                    pw.Text(
                      'Provider: ___________________________',
                      style: pw.TextStyle(fontSize: 8, color: darkText),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Created with MatCare Maternal Health',
                    style: pw.TextStyle(fontSize: 7, color: mutedText),
                  ),
                  pw.Text(
                    'Last Updated: ${DateFormat("d MMM yyyy, h:mm a").format(plan.updatedAt)}',
                    style: pw.TextStyle(fontSize: 7, color: mutedText),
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

  static pw.Widget _buildHeader(BirthPlan plan) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'MY BIRTH PREFERENCES & LABOR PLAN',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: primaryPink,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Hospital Bag & Labor/Delivery Team Reference',
              style: pw.TextStyle(fontSize: 9, color: mutedText),
            ),
          ],
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: pw.BoxDecoration(
            color: lightBg,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: borderColor),
          ),
          child: pw.Text(
            'CONFIDENTIAL MEDICAL PREFERENCES',
            style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: darkHeader),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildPatientBar(BirthPlan plan) {
    final patientName = plan.motherName.trim().isNotEmpty ? plan.motherName.trim() : 'Expectant Mother';
    final partner = plan.partnerOrSupport?.trim().isNotEmpty == true ? plan.partnerOrSupport!.trim() : 'Support Partner';
    final provider = plan.providerName?.trim().isNotEmpty == true ? plan.providerName!.trim() : 'Assigned Provider';
    final facility = plan.facilityName?.trim().isNotEmpty == true ? plan.facilityName!.trim() : 'Maternity Facility';
    final edd = plan.estimatedDueDate?.trim().isNotEmpty == true ? plan.estimatedDueDate!.trim() : 'Estimated';
    final bloodType = plan.bloodType?.trim().isNotEmpty == true ? plan.bloodType!.trim() : 'On File';
    final gbs = plan.isGbsPositive != null ? (plan.isGbsPositive! ? 'Positive (Antibiotics indicated)' : 'Negative') : 'Pending';

    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: lightBg,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: borderColor),
      ),
      child: pw.Column(
        children: [
          pw.Row(
            children: [
              _infoTile('Mother / Patient', patientName, isBold: true),
              _infoTile('Partner / Doula', partner),
              _infoTile('OB / Midwife', provider),
              _infoTile('Birth Facility', facility),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            children: [
              _infoTile('Due Date (EDD)', edd),
              _infoTile('Blood Type', bloodType),
              _infoTile('GBS Status', gbs, isAlert: plan.isGbsPositive == true),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _infoTile(String label, String value, {bool isBold = false, bool isAlert = false}) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 7, color: mutedText)),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isAlert ? primaryPink : darkHeader,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSectionBox({
    required String title,
    required List<String> items,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: borderColor, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: primaryPink,
            ),
          ),
          pw.SizedBox(height: 4),
          ...items.map(
            (item) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2.5),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('- ', style: pw.TextStyle(fontSize: 8, color: primaryPink, fontWeight: pw.FontWeight.bold)),
                  pw.Expanded(
                    child: pw.Text(
                      item,
                      style: pw.TextStyle(fontSize: 7.5, color: darkText, height: 1.2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Direct print or print preview
  static Future<void> printOrPreview(BuildContext context, BirthPlan plan) async {
    final pdfBytes = await generatePdfBytes(plan);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'MatCare_Birth_Plan.pdf',
    );
  }

  /// Share PDF via system share sheet
  static Future<void> sharePdf(BirthPlan plan) async {
    final pdfBytes = await generatePdfBytes(plan);
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'MatCare_Birth_Plan.pdf',
    );
  }
}
