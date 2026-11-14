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
    headlineFirstLine: 'Your care details',
    headlineSecondLine: 'in one place',
    description: 'Save appointment information, an emergency contact, and personal health notes on this device.',
    buttonLabel: 'Continue',
  ),
  OnboardingPageData(
    headlineFirstLine: 'Find care',
    headlineSecondLine: 'nearby',
    description: 'Explore facility listings, distance, contact details, and listed services. Details may be incomplete or out of date.',
    buttonLabel: 'Continue',
  ),
  OnboardingPageData(
    headlineFirstLine: 'Organize your',
    headlineSecondLine: 'pregnancy journey',
    description: 'Create a local profile to keep your personal health details together. MatCare does not replace your maternity care team.',
    buttonLabel: 'Get started',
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
  final VoidCallback? onCreateAccount;

  const OnboardingPageContent({
    super.key,
    required this.data,
    required this.pageIndex,
    required this.totalPages,
    required this.onPrimaryAction,
    this.onSignIn,
    this.onCreateAccount,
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
        if (onSignIn != null) ...[
          const SizedBox(height: 14),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSignIn,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: AppTheme.bodyText.copyWith(fontSize: 14),
                    children: [
                      const TextSpan(text: 'Already have an account? '),
                      TextSpan(
                        text: 'Sign in',
                        style: TextStyle(
                          color: MatCareTheme.blushPink,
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
        ],

        if (onCreateAccount != null) ...[
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: onCreateAccount,
              child: const Text('Create an account'),
            ),
          ),
        ],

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
