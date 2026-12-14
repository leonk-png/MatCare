import 'package:flutter/material.dart';

import '../services/onboarding_storage.dart';
import '../services/clerk_auth_service.dart';
import '../services/auth_notifier.dart';
import '../services/profile_sync_service.dart';
import '../services/partner_role_controller.dart';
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
    setState(() => _error = null);
    String route = '/onboarding';
    try {
      await AuthNotifier.instance.initialize();
      final user = ClerkAuthService.isAvailable
          ? AuthNotifier.instance.user
          : null;
      final completedIntro = await OnboardingStorage.isOnboardingComplete();
      if (user != null) {
        if (matCareRoleController.isPartner) {
          route = '/partner-dashboard';
        } else {
          final profile = await ProfileSyncService.syncAfterAuth(user);
          route = profile.onboardingComplete ? '/home' : '/health-onboarding';
        }
      } else if (completedIntro) {
        if (!ClerkAuthService.isAvailable) {
          final profile = await OnboardingStorage.loadProfileDraft();
          route = profile.onboardingComplete ? '/home' : '/health-onboarding';
        } else {
          route = '/login';
        }
      }
    } catch (e) {
      debugPrint('Onboarding storage error: $e');
      if (mounted) {
        setState(
          () => _error = 'MatCare could not retrieve your saved profile. Check your connection and retry.',
        );
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final logoSize = (MediaQuery.sizeOf(context).shortestSide * 0.55).clamp(
      180.0,
      300.0,
    );
    return Scaffold(
      backgroundColor: AppTheme.deepPlum,
      body: Center(
        child: _error == null
            ? Image.asset(
                'logo.png',
                width: logoSize,
                height: logoSize,
                semanticLabel: 'MatCare',
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.favorite_rounded,
                  size: 72,
                  color: MatCareTheme.accentHeadline,
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: MatCareTheme.emergency,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: MatCareTheme.bodyText,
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
