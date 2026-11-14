import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shared onboarding header: back button, step counter, skip action.
class OnboardingHeader extends StatelessWidget {
  final int currentStep; // 1-based
  final int totalSteps;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  const OnboardingHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    this.onBack,
    this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            // Back button in translucent circular container.
            GestureDetector(
              onTap: onBack,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: MatCareTheme.inputSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_left_rounded,
                  color: MatCareTheme.white,
                  size: 22,
                ),
              ),
            ),

            // Step counter.
            Expanded(
              child: Text(
                '$currentStep of $totalSteps',
                textAlign: TextAlign.center,
                style: MatCareTheme.stepCounter,
              ),
            ),

            // Skip action.
            GestureDetector(
              onTap: onSkip,
              child: Text('Skip', style: MatCareTheme.skipText),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Progress bar.
        OnboardingProgressBar(progress: currentStep / totalSteps),
      ],
    );
  }
}

/// Thin horizontal progress indicator.
class OnboardingProgressBar extends StatelessWidget {
  final double progress; // 0.0 – 1.0

  const OnboardingProgressBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          height: 3,
          width: double.infinity,
          decoration: BoxDecoration(
            color: MatCareTheme.progressTrack,
            borderRadius: BorderRadius.circular(1.5),
          ),
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInOut,
            width: constraints.maxWidth * progress.clamp(0.0, 1.0),
            height: 3,
            decoration: BoxDecoration(
              color: MatCareTheme.primaryPink,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
        );
      },
    );
  }
}

/// Two-line serif heading used on every onboarding step.
class OnboardingHeading extends StatelessWidget {
  final String firstLine;
  final String secondLine;
  final double fontSize;

  const OnboardingHeading({
    super.key,
    required this.firstLine,
    required this.secondLine,
    this.fontSize = 34,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(firstLine, style: MatCareTheme.headlineWhite(fontSize: fontSize)),
        Text(
          secondLine,
          style: MatCareTheme.headlineAccent(fontSize: fontSize),
        ),
      ],
    );
  }
}
