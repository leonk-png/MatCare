import 'package:flutter/material.dart';

import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';

/// Splash screen that reads the onboarding completion flag
/// and routes the user to the appropriate initial screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _routeUser();
  }

  Future<void> _routeUser() async {
    // Ensure widget is still mounted before proceeding.
    if (!mounted) return;
    String route = '/onboarding';
    try {
      final completedIntro = await OnboardingStorage.isOnboardingComplete();
      if (completedIntro) {
        final profile = await OnboardingStorage.loadProfileDraft();
        route = profile.onboardingComplete ? '/home' : '/health-onboarding';
      }
    } catch (e) {
      // Log the error; fallback to onboarding screen.
      debugPrint('Onboarding storage error: $e');
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.deepPlum,
      body: Center(
        child: _error == null
            ? Image.asset(
                'logo.png',
                width: 300,
                height: 300,
                semanticLabel: 'MatCare',
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.favorite_rounded,
                  size: 72,
                  color: Colors.white,
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _routeUser,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
