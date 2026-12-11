import 'package:flutter/material.dart';

import '../models/postpartum_data.dart';
import '../services/postpartum_storage.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';

/// Interactive clinical assessment for the Edinburgh Postnatal Depression Scale (EPDS).
/// 10 standardized questions with immediate clinical guidance and self-harm safeguards.
class EpdsScreeningScreen extends StatefulWidget {
  const EpdsScreeningScreen({super.key});

  @override
  State<EpdsScreeningScreen> createState() => _EpdsScreeningScreenState();
}

class _EpdsScreeningScreenState extends State<EpdsScreeningScreen> {
  // Store selected score for each of the 10 questions (null if unanswered)
  final Map<int, int> _selectedAnswers = {};
  bool _isSubmitted = false;
  EpdsAssessment? _latestAssessment;

  bool get _allAnswered => _selectedAnswers.length == EpdsQuestionsData.questions.length;

  int get _calculatedScore => _selectedAnswers.values.fold(0, (sum, val) => sum + val);

  bool get _hasSelfHarmFlag => (_selectedAnswers[9] ?? 0) > 0;

  Future<void> _submitAssessment() async {
    if (!_allAnswered) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all 10 questions to complete the screening.'),
          backgroundColor: MatCareTheme.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final scoresList = List<int>.generate(
      EpdsQuestionsData.questions.length,
      (index) => _selectedAnswers[index] ?? 0,
    );
    final total = _calculatedScore;
    final selfHarm = _hasSelfHarmFlag;
    final rec = EpdsAssessment.determineRecommendation(total, selfHarm);

    final assessment = EpdsAssessment(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      recordedAt: DateTime.now(),
      scores: scoresList,
      totalScore: total,
      hasSelfHarmFlag: selfHarm,
      clinicalRecommendation: rec,
    );

    await PostpartumStorage.saveEpdsAssessment(assessment);
    if (!mounted) return;
    setState(() {
      _isSubmitted = true;
      _latestAssessment = assessment;
    });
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
        title: const Text('Postnatal Emotional Check-in'),
        elevation: 0,
        backgroundColor: surfaceColor,
      ),
      body: ResponsiveContent(
        maxWidth: 760,
        child: _isSubmitted && _latestAssessment != null
            ? _buildResultsView(_latestAssessment!, surfaceColor, textColor, mutedColor, borderColor)
            : _buildQuestionsView(surfaceColor, textColor, mutedColor, borderColor),
      ),
    );
  }

  Widget _buildQuestionsView(Color surface, Color text, Color muted, Color border) {
    return Column(
      children: [
        // Informational Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: MatCareTheme.blushPink.withOpacity(0.3),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: MatCareTheme.primaryPink, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Edinburgh Postnatal Depression Scale (EPDS). Please choose the answer that comes closest to how you have felt over the past 7 days.',
                  style: TextStyle(fontSize: 12, color: text, height: 1.3),
                ),
              ),
            ],
          ),
        ),

        // Questions List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: EpdsQuestionsData.questions.length,
            itemBuilder: (context, index) {
              final q = EpdsQuestionsData.questions[index];
              final qNumber = q['number'] as int;
              final qText = q['text'] as String;
              final options = q['options'] as List<Map<String, dynamic>>;
              final selectedScore = _selectedAnswers[index];

              final isSelfHarm = qNumber == 10;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelfHarm ? MatCareTheme.warning.withOpacity(0.5) : border,
                    width: isSelfHarm ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: isSelfHarm ? MatCareTheme.warning : MatCareTheme.primaryPink,
                          child: Text(
                            '$qNumber',
                            style: TextStyle(fontSize: 11, color: MatCareTheme.onAccentColor(context), fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            qText,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isSelfHarm
                                  ? MatCareTheme.accentTextColor(context)
                                  : text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...options.map((opt) {
                      final optText = opt['text'] as String;
                      final score = opt['score'] as int;
                      final isChosen = selectedScore == score;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: isChosen ? MatCareTheme.blushPink.withOpacity(0.3) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: RadioListTile<int>(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          title: Text(optText, style: TextStyle(fontSize: 12.5, color: text)),
                          value: score,
                          groupValue: selectedScore,
                          activeColor: MatCareTheme.primaryPink,
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedAnswers[index] = val);
                            }
                          },
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),

        // Bottom Submission Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: surface,
            border: Border(top: BorderSide(color: border)),
          ),
          child: SafeArea(
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _allAnswered ? _submitAssessment : null,
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: Text(
                  _allAnswered
                      ? 'View Results & Guidance'
                      : 'Answer All Questions (${_selectedAnswers.length}/10)',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MatCareTheme.primaryPink,
                  foregroundColor: MatCareTheme.onAccentColor(context),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsView(EpdsAssessment assessment, Color surface, Color text, Color muted, Color border) {
    final isCritical = assessment.hasSelfHarmFlag || assessment.totalScore >= 13;
    final isModerate = assessment.totalScore >= 10 && assessment.totalScore < 13;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Score Header Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isCritical
                ? const Color(0xFFFFF1F2)
                : (isModerate ? const Color(0xFFFEF3C7) : const Color(0xFFF0FDF4)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCritical
                  ? MatCareTheme.primaryPink
                  : (isModerate ? Colors.amber : Colors.green),
            ),
          ),
          child: Column(
            children: [
              Icon(
                isCritical
                    ? Icons.healing_rounded
                    : (isModerate ? Icons.sentiment_dissatisfied_rounded : Icons.sentiment_very_satisfied_rounded),
                size: 48,
                color: isCritical
                    ? MatCareTheme.primaryPink
                    : (isModerate ? Colors.amber.shade800 : Colors.green.shade700),
              ),
              const SizedBox(height: 12),
              Text(
                'EPDS Score: ${assessment.totalScore} / 30',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isCritical
                      ? MatCareTheme.primaryPink
                      : (isModerate ? Colors.amber.shade900 : Colors.green.shade800),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isCritical
                    ? 'Clinical Support Strongly Advised'
                    : (isModerate ? 'Mild to Moderate Postnatal Distress' : 'Low Depressive Risk'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: text,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Urgent Self-Harm Alert if Flagged
        if (assessment.hasSelfHarmFlag) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.shade300, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.red.shade800, size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Immediate Support Available (24/7)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red.shade900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'You noted having thoughts of self-harm. You are not alone, and help is available right now. Please reach out to your doctor, go to the nearest emergency room, or call/text 988 (National Suicide & Crisis Lifeline) or the National Maternal Mental Health Hotline at 1-833-TLC-MAMA (1-833-852-6262).',
                  style: TextStyle(fontSize: 12.5, color: Colors.red.shade900, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Clinical Recommendation
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Clinical Recommendation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: text)),
              const SizedBox(height: 8),
              Text(
                assessment.clinicalRecommendation,
                style: TextStyle(fontSize: 13, color: text, height: 1.4),
              ),
              const Divider(height: 24),
              Text(
                'About the EPDS Screening:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: muted),
              ),
              const SizedBox(height: 4),
              Text(
                'The Edinburgh Postnatal Depression Scale is a widely recognized screening questionnaire, not a diagnostic tool. Scores above 10 or 13 identify women who may benefit from professional evaluation.',
                style: TextStyle(fontSize: 11.5, color: muted, height: 1.3),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: MatCareTheme.primaryPink,
            foregroundColor: MatCareTheme.onAccentColor(context),
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Return to Postpartum Dashboard'),
        ),
      ],
    );
  }
}
