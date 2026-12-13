import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../models/maternal_profile.dart';
import '../../services/onboarding_storage.dart';
import '../../services/profile_sync_service.dart';
import '../../services/worker_api_client.dart';
import '../../widgets/onboarding_header.dart';
import '../../widgets/matcare_widgets.dart';

import 'pregnancy_timeline_step.dart';
import 'conditions_step.dart';
import 'allergies_step.dart';
import 'height_step.dart';
import 'weight_step.dart';
import 'blood_type_step.dart';
import 'emergency_contact_step.dart';
import 'notification_preferences_step.dart';

/// Complete 8-step Maternal Health Onboarding orchestrator.
class HealthOnboardingScreen extends StatefulWidget {
  const HealthOnboardingScreen({super.key});

  @override
  State<HealthOnboardingScreen> createState() => _HealthOnboardingScreenState();
}

class _HealthOnboardingScreenState extends State<HealthOnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStepIndex = 0; // 0-based: 0 to 7
  static const int _totalSteps = 8;
  bool _saving = false;
  bool _loadingProfile = true;

  late MaternalProfile _profile;

  final List<List<String>> _stepHeadings = const [
    ['Your pregnancy', 'timeline'],
    ['Pre-existing', 'conditions'],
    ['Known', 'allergies'],
    ['Your', 'height'],
    ['Your', 'weight'],
    ['Blood', 'type'],
    ['Emergency', 'contact'],
    ['Stay', 'informed'],
  ];

  @override
  void initState() {
    super.initState();
    _profile = MaternalProfile.initial();
    _loadSavedDraft();
  }

  Future<void> _loadSavedDraft() async {
    try {
      final draft = await OnboardingStorage.loadProfileDraft();
      if (mounted) {
        setState(() {
          _profile = draft;
        });
      }
    } catch (_) {
      // Continue with an empty profile if local storage is unavailable.
    } finally {
      if (mounted) {
        setState(() {
          _loadingProfile = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onProfileUpdated(MaternalProfile updated) {
    setState(() {
      _profile = updated;
    });
    // Persist draft in background
    OnboardingStorage.saveProfileDraft(updated);
  }

  void _onBack() {
    if (_currentStepIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }
  }

  void _onSkip() {
    if (_loadingProfile || _saving) return;
    if (_currentStepIndex < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      // Skipped on last step -> finish with safe defaults
      _finishOnboarding();
    }
  }

  void _onContinue() {
    if (_loadingProfile || _saving) return;
    if (_currentStepIndex < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  Future<void> _finishOnboarding() async {
    if (_saving) return;
    setState(() {
      _saving = true;
    });

    try {
      await ProfileSyncService.saveCompletedOnboarding(_profile);
      if (!mounted) return;
      // Navigate to Home screen
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
    } catch (error) {
      if (!mounted) return;
      if (error is ProfileAccountSyncException) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_accountSyncFailureMessage(error.cause)} Your answers are still here; tap Start My Journey to retry.',
            ),
            backgroundColor: MatCareTheme.emergency,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'MatCare could not save your profile on this device. Please try again.',
            ),
            backgroundColor: MatCareTheme.emergency,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  String _accountSyncFailureMessage(Object error) {
    if (error is WorkerApiException) {
      final detail = switch (error.code) {
        'AUTHENTICATION_NOT_CONFIGURED' =>
          'Account sync is not configured on the server.',
        'INVALID_TOKEN' => 'The server could not verify your sign-in. Sign out and sign in again.',
        'AUTHENTICATION_REQUIRED' =>
          'Your account session could not be verified. Sign in again to sync.',
        'REQUEST_TIMEOUT' => 'The server took too long to respond.',
        'API_URL_NOT_CONFIGURED' =>
          'The account sync server is not configured.',
        _ => error.message,
      };
      return 'Your profile is saved on this device. $detail You can continue using MatCare; account sync can be retried later.';
    }

    return 'Your profile is saved on this device, but account sync could not connect. You can continue using MatCare; account sync can be retried later.';
  }

  @override
  Widget build(BuildContext context) {
    final heading = _stepHeadings[_currentStepIndex];

    return Scaffold(
      backgroundColor: MatCareTheme.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          child: ResponsiveContent(
            maxWidth: 640,
            child: Column(
              children: [
                // ── Header (Sticky) ──
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 8.0,
                  ),
                  child: OnboardingHeader(
                    currentStep: _currentStepIndex + 1,
                    totalSteps: _totalSteps,
                    onBack: _onBack,
                    onSkip: _onSkip,
                  ),
                ),

                const SizedBox(height: 12),

                // ── Step Title (Sticky across steps) ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: OnboardingHeading(
                      firstLine: heading[0],
                      secondLine: heading[1],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ── PageView for Steps ──
                Expanded(
                  child: _loadingProfile
                      ? const Center(child: CircularProgressIndicator())
                      : PageView(
                          controller: _pageController,
                          physics: const BouncingScrollPhysics(),
                          onPageChanged: (index) {
                            setState(() {
                              _currentStepIndex = index;
                            });
                          },
                          children: [
                            PregnancyTimelineStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                            ConditionsStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                            AllergiesStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                            HeightStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                            WeightStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                            BloodTypeStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                            EmergencyContactStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                            NotificationPreferencesStep(
                              profile: _profile,
                              onChanged: _onProfileUpdated,
                            ),
                          ],
                        ),
                ),

                // ── Bottom Action Button (Sticky) ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: PrimaryButton(
                    label: _currentStepIndex == _totalSteps - 1
                        ? 'Start My Journey'
                        : 'Continue',
                    loading: _saving,
                    onTap: _onContinue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
