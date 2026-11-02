import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../services/onboarding_storage.dart';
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
    final draft = await OnboardingStorage.loadProfileDraft();
    if (mounted) {
      setState(() {
        _profile = draft;
      });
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
      final finalProfile = _profile.copyWith(onboardingComplete: true);
      await OnboardingStorage.saveProfileDraft(finalProfile);
      await OnboardingStorage.markOnboardingComplete();
      unawaited(_capturePostHogEvent('health_onboarding_completed'));

      if (!mounted) return;
      // Navigate to Home screen
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save profile: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _capturePostHogEvent(String event) async {
    try {
      await const MethodChannel(
        'com.example.flutter_application_1/posthog_identity',
      ).invokeMethod<void>('capture', {'event': event});
    } on MissingPluginException {
      // PostHog's native client is currently configured for Android only.
    } on PlatformException {
      // Analytics must not interrupt a successful onboarding flow.
    }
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
          child: Column(
            children: [
              // ── Header (Sticky) ──
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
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
                child: PageView(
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
    );
  }
}
