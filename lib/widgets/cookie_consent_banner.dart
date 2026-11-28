import 'package:flutter/material.dart';

import '../services/tracking_consent_service.dart';
import '../theme/app_theme.dart';

/// Interactive Cookie & Tracking Consent Banner.
/// Displayed at the bottom of the screen until user makes a choice.
class CookieConsentBanner extends StatelessWidget {
  const CookieConsentBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TrackingConsentState>(
      valueListenable: TrackingConsentService.instance.consentNotifier,
      builder: (context, state, _) {
        if (state.hasAnswered) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MatCareTheme.cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MatCareTheme.border, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.cookie_outlined,
                    color: MatCareTheme.primaryPink,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: const Text(
                      'Privacy & Cookie Preferences',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'MatCare stores your maternal health records and preferences locally with hardware encryption. With your consent, we use privacy-preserving analytics to detect errors and improve stability. We never sell your data or track you across apps.',
                style: MatCareTheme.bodyText.copyWith(
                  fontSize: 13,
                  color: const Color(0xFFCBD5E1),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pushNamed(
                    '/policies',
                    arguments: {'initialTab': 2}, // Cookie Policy
                  );
                },
                child: const Text(
                  'Learn more in our Cookie Policy & Privacy Policy →',
                  style: TextStyle(
                    color: MatCareTheme.primaryPink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MatCareTheme.secondaryText,
                      side: const BorderSide(color: MatCareTheme.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => showCookieConsentModal(context),
                    child: const Text(
                      'Customize',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: MatCareTheme.inputSurface,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      TrackingConsentService.instance.rejectNonEssential();
                    },
                    child: const Text(
                      'Reject Non-Essential',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: MatCareTheme.primaryPink,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      TrackingConsentService.instance.acceptAll();
                    },
                    child: const Text(
                      'Accept All',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Opens the detailed Cookie & Tracking preferences modal dialog.
Future<void> showCookieConsentModal(BuildContext context) async {
  final current = TrackingConsentService.instance.consentNotifier.value;
  bool functional = current.functional;
  bool analytics = current.analytics;

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: MatCareTheme.cardSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: MatCareTheme.border),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.tune_rounded,
                  color: MatCareTheme.primaryPink,
                  size: 22,
                ),
                SizedBox(width: 8),
                Text(
                  'Cookie & Tracking Settings',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Customize which technologies MatCare is permitted to use. Your encrypted maternal records always remain securely on your device.',
                    style: TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Strictly Necessary Tier
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MatCareTheme.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MatCareTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '1. Strictly Necessary Storage',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: MatCareTheme.primaryDark,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Always Active',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Essential for hardware-backed local encryption (Keystore/Keychain), language preference, and session safety.',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Functional Tier
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MatCareTheme.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MatCareTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '2. Functional & Map Cache',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Switch(
                              value: functional,
                              activeThumbColor: MatCareTheme.primaryPink,
                              onChanged: (val) {
                                setState(() => functional = val);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Remembers UI state and caches vector map tiles to reduce mobile data usage during care searches.',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Analytics Tier
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MatCareTheme.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MatCareTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '3. Analytics & Diagnostics',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Switch(
                              value: analytics,
                              activeThumbColor: MatCareTheme.primaryPink,
                              onChanged: (val) {
                                setState(() => analytics = val);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Anonymous crash reports and performance telemetry to detect bugs. Never tracks you across other apps or websites.',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  TrackingConsentService.instance.rejectNonEssential();
                  Navigator.of(ctx).pop();
                },
                child: const Text(
                  'Reject Non-Essential',
                  style: TextStyle(color: MatCareTheme.secondaryText),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: MatCareTheme.primaryPink,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  TrackingConsentService.instance.updateConsent(
                    functional: functional,
                    analytics: analytics,
                  );
                  Navigator.of(ctx).pop();
                },
                child: const Text(
                  'Save Preferences',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
