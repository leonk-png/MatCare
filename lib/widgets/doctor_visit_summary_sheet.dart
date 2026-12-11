import 'package:flutter/material.dart';

import '../models/fundal_height_reading.dart';
import '../services/doctor_visit_report_service.dart';
import '../theme/app_theme.dart';

/// Modal bottom sheet allowing expectant mothers to review their clinical summary,
/// add questions for the doctor, record fundal height, and generate a 1-page PDF.
class DoctorVisitSummarySheet extends StatefulWidget {
  const DoctorVisitSummarySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: MatCareTheme.surfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const DoctorVisitSummarySheet(),
    );
  }

  @override
  State<DoctorVisitSummarySheet> createState() => _DoctorVisitSummarySheetState();
}

class _DoctorVisitSummarySheetState extends State<DoctorVisitSummarySheet> {
  bool _loading = true;
  DoctorVisitReportData? _data;
  final TextEditingController _questionCtrl = TextEditingController();
  final TextEditingController _fundalCtrl = TextEditingController();
  List<String> _questions = [];
  bool _generatingPdf = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _questionCtrl.dispose();
    _fundalCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final reportData = await DoctorVisitReportService.loadReportData();
    if (mounted) {
      setState(() {
        _data = reportData;
        _questions = List.from(reportData.questionsForDoctor);
        if (reportData.fundalHeightHistory.isNotEmpty) {
          _fundalCtrl.text = reportData.fundalHeightHistory.first.valueCm.toStringAsFixed(1);
        }
        _loading = false;
      });
    }
  }

  Future<void> _addQuestion(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _questions.add(trimmed);
      _questionCtrl.clear();
    });
    await ClinicVisitDataStorage.saveDoctorQuestions(_questions);
  }

  Future<void> _removeQuestion(int index) async {
    setState(() {
      _questions.removeAt(index);
    });
    await ClinicVisitDataStorage.saveDoctorQuestions(_questions);
  }

  Future<void> _saveFundalHeight() async {
    final val = double.tryParse(_fundalCtrl.text.trim());
    if (val != null && val > 0) {
      await ClinicVisitDataStorage.saveFundalHeight(
        FundalHeightReading(valueCm: val, recordedAt: DateTime.now()),
      );
    }
  }

  Future<void> _generatePdf({bool shareDirectly = false}) async {
    await _saveFundalHeight();
    setState(() => _generatingPdf = true);

    try {
      // Reload fresh data with new questions and fundal height
      final freshData = await DoctorVisitReportService.loadReportData();
      if (shareDirectly) {
        await DoctorVisitReportService.shareReportPdf(freshData);
      } else {
        await DoctorVisitReportService.printOrShareReport(freshData);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not generate PDF: ${e.toString()}'),
          backgroundColor: MatCareTheme.emergency,
        ),
      );
    } finally {
      if (mounted) setState(() => _generatingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = MatCareTheme.textColor(context);
    final surfaceColor = MatCareTheme.surfaceColor(context);
    final borderColor = MatCareTheme.borderColor(context);
    final mutedColor = MatCareTheme.mutedColor(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    if (_loading || _data == null) {
      return Container(
        padding: const EdgeInsets.all(32),
        height: 240,
        child: Center(
          child: CircularProgressIndicator(color: MatCareTheme.primaryPink),
        ),
      );
    }

    final data = _data!;
    final gestAge = data.timeline != null
        ? 'Week ${data.timeline!.week}'
        : 'Week ${data.profile.pregnancyWeekNumber ?? 12}';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: bottomInset + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MatCareTheme.primaryPink.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_rounded,
                      color: MatCareTheme.primaryPink,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Doctor’s Visit Summary',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Generates a tidy 1-page clinical PDF for your OB/GYN or midwife.',
                          style: TextStyle(fontSize: 12.5, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Snapshot Stats Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MatCareTheme.secondarySurfaceColor(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _statItem('Timeline', gestAge, MatCareTheme.primaryPink),
                        _statItem(
                          'BP Readings',
                          '${data.bloodPressureHistory.length} logs',
                          data.hasElevatedBpAlert ? MatCareTheme.emergency : MatCareTheme.successText,
                        ),
                        _statItem('Weight Logs', '${data.weightHistory.length} logs', textColor),
                        _statItem('Symptoms', '${data.symptomHistory.length} logs', const Color(0xFFF57C00)),
                      ],
                    ),
                    if (data.hasElevatedBpAlert) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: MatCareTheme.emergency.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, size: 16, color: MatCareTheme.emergency),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'BP reading ≥ 140/90 detected — highlighted on PDF for preeclampsia check.',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: MatCareTheme.emergency,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Optional Fundal Height Input
              Text(
                'Fundal Height (Optional)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: textColor),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _fundalCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: textColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'e.g. 24.0 (measured in cm)',
                  hintStyle: TextStyle(color: mutedColor, fontSize: 13),
                  suffixText: 'cm',
                  isDense: true,
                  filled: true,
                  fillColor: surfaceColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                ),
              ),
              const SizedBox(height: 18),

              // Questions for Doctor Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Questions for Your Clinician',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor),
                  ),
                  Text(
                    '${_questions.length} included',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Quick Question Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _quickQuestionChip('+ Safe pain medications?'),
                    const SizedBox(width: 6),
                    _quickQuestionChip('+ Which vaccines today?'),
                    const SizedBox(width: 6),
                    _quickQuestionChip('+ Is my swelling normal?'),
                    const SizedBox(width: 6),
                    _quickQuestionChip('+ Birth plan questions'),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Question Input
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionCtrl,
                      style: TextStyle(color: textColor, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Add a question to discuss...',
                        hintStyle: TextStyle(color: mutedColor, fontSize: 13),
                        isDense: true,
                        filled: true,
                        fillColor: surfaceColor,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                      ),
                      onSubmitted: _addQuestion,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: MatCareTheme.primaryPink),
                    icon: const Icon(Icons.add, size: 20),
                    onPressed: () => _addQuestion(_questionCtrl.text),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Questions List
              if (_questions.isNotEmpty)
                Column(
                  children: List.generate(_questions.length, (idx) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          Text('${idx + 1}. ', style: TextStyle(fontWeight: FontWeight.bold, color: MatCareTheme.accentTextColor(context), fontSize: 12)),
                          Expanded(
                            child: Text(
                              _questions[idx],
                              style: TextStyle(fontSize: 12.5, color: textColor),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, size: 16, color: mutedColor),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _removeQuestion(idx),
                          ),
                        ],
                      ),
                    );
                  }),
                ),

              const SizedBox(height: 22),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        foregroundColor: MatCareTheme.primaryPink,
                        side: BorderSide(color: MatCareTheme.primaryPink),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('Share PDF', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: _generatingPdf ? null : () => _generatePdf(shareDirectly: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: MatCareTheme.primaryPink,
                        foregroundColor: MatCareTheme.onAccentColor(context),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: _generatingPdf
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.print_rounded, size: 18),
                      label: Text(
                        _generatingPdf ? 'Generating...' : 'Print / Preview 1-Page PDF',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: _generatingPdf ? null : () => _generatePdf(shareDirectly: false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, color: MatCareTheme.mutedColor(context))),
      ],
    );
  }

  Widget _quickQuestionChip(String text) {
    return ActionChip(
      label: Text(text, style: const TextStyle(fontSize: 11)),
      backgroundColor: MatCareTheme.surfaceColor(context),
      side: BorderSide(color: MatCareTheme.borderColor(context)),
      onPressed: () {
        final clean = text.replaceAll('+ ', '');
        _addQuestion(clean);
      },
    );
  }
}
