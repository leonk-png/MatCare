import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Data model for a single onboarding page.
class OnboardingPageData {
  final String headlineFirstLine;
  final String headlineSecondLine;
  final String description;
  final String buttonLabel;

  const OnboardingPageData({
    required this.headlineFirstLine,
    required this.headlineSecondLine,
    required this.description,
    required this.buttonLabel,
  });
}

/// The three MatCare onboarding page definitions.
const List<OnboardingPageData> kOnboardingPages = [
  OnboardingPageData(
    headlineFirstLine: 'Connect with',
    headlineSecondLine: 'your care team',
    description: 'Book appointments with certified midwives and OB-GYNs. Get answers whenever you need them.',
    buttonLabel: 'Continue',
  ),
  OnboardingPageData(
    headlineFirstLine: 'Track your',
    headlineSecondLine: 'pregnancy journey',
    description: 'Monitor your baby\'s growth, log symptoms, and keep all your health records in one beautiful place.',
    buttonLabel: 'Continue',
  ),
  OnboardingPageData(
    headlineFirstLine: 'Your journey,',
    headlineSecondLine: 'guided with love',
    description: 'Personalised maternity care and expert guidance, every step of the way from first trimester to beyond.',
    buttonLabel: 'Create Account',
  ),
];

/// Renders the bottom content section (indicators, headline, description,
/// CTA button) for a single onboarding page.
///
/// This widget is intentionally layout-only — navigation callbacks are
/// provided by the parent [OnboardingScreen].
class OnboardingPageContent extends StatelessWidget {
  final OnboardingPageData data;
  final int pageIndex;
  final int totalPages;
  final VoidCallback onPrimaryAction;

  /// Callback to navigate to sign-in.
  final VoidCallback? onSignIn;

  const OnboardingPageContent({
    super.key,
    required this.data,
    required this.pageIndex,
    required this.totalPages,
    required this.onPrimaryAction,
    this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Headline ──────────────────────────────────────────────────
        Text(data.headlineFirstLine, style: AppTheme.headlineWhite),
        Text(data.headlineSecondLine, style: AppTheme.headlineAccent),
        const SizedBox(height: 16),

        // ── Description ───────────────────────────────────────────────
        Text(data.description, style: AppTheme.bodyText),
        const SizedBox(height: 36),

        // ── CTA Button ────────────────────────────────────────────────
        _MatCareButton(label: data.buttonLabel, onTap: onPrimaryAction),

        // ── Sign-in prompt ────────────────────────────────────────────
        const SizedBox(height: 14),
        Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onSignIn,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: AppTheme.bodyText.copyWith(fontSize: 14),
                  children: [
                    const TextSpan(text: 'Already have an account? '),
                    TextSpan(
                      text: 'Sign in',
                      style: TextStyle(
                        color: MatCareTheme.lavenderAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 8),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _MatCareButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MatCareButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryPink,
          foregroundColor: AppTheme.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(label, style: AppTheme.buttonLabel),
      ),
    );
  }
}
