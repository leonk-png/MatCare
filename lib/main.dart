import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_localizations.dart';
import 'services/locale_controller.dart';
import 'services/theme_controller.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/sign_in_screen.dart';
import 'screens/auth/create_account_screen.dart';
import 'screens/auth/change_password_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/onboarding/health_onboarding_screen.dart';
import 'screens/main_navigation_scaffold.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/health_summary_share_screen.dart';
import 'screens/sos_emergency_screen.dart';
import 'screens/calorie_scanner_screen.dart';
import 'screens/policy_viewer_screen.dart';
import 'screens/partner/mother_partner_sharing_screen.dart';
import 'screens/partner/partner_navigation_scaffold.dart';
import 'screens/partner/partner_sign_in_screen.dart';
import 'screens/partner/partner_sign_up_screen.dart';
import 'services/matcare_notification_service.dart';
import 'services/partner_role_controller.dart';
import 'services/tracking_consent_service.dart';
import 'widgets/auth_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force portrait orientation for onboarding and primary usage.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await matCareLocaleController.load();
  await matCareThemeController.load();
  await matCareRoleController.load();
  await TrackingConsentService.instance.load();
  await MatCareNotificationService.instance.initialize();

  runApp(const MatCareApp());
}

class MatCareApp extends StatelessWidget {
  const MatCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: matCareLocaleController,
      builder: (context, locale, _) => ValueListenableBuilder<ThemeMode>(
        valueListenable: matCareThemeController,
        builder: (context, themeMode, _) => MaterialApp(
          navigatorKey: matCareNavigatorKey,
          title: 'MatCare',
          debugShowCheckedModeBanner: false,
          theme: MatCareTheme.lightTheme,
          darkTheme: MatCareTheme.themeData,
          themeMode: themeMode,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],

        // Named route table
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/health-summary': (context) => const HealthSummaryShareScreen(token: ''),
          '/onboarding': (context) => const OnboardingScreen(),
          '/health-onboarding': (context) => const AuthGuard(
            routeName: '/health-onboarding',
            child: HealthOnboardingScreen(),
          ),
          '/home': (context) => AuthGuard(
            routeName: '/home',
            child: ValueListenableBuilder<String>(
              valueListenable: matCareRoleController,
              builder: (context, role, _) => role == 'partner'
                  ? const PartnerNavigationScaffold()
                  : const MainNavigationScaffold(initialIndex: 0),
            ),
          ),
          '/partner-dashboard': (context) => const AuthGuard(
            routeName: '/partner-dashboard',
            child: PartnerNavigationScaffold(),
          ),
          '/partner-sharing': (context) => const AuthGuard(
            routeName: '/partner-sharing',
            child: MotherPartnerSharingScreen(),
          ),
          '/journey': (context) => const AuthGuard(
            routeName: '/journey',
            child: MainNavigationScaffold(initialIndex: 1),
          ),
          '/find-care': (context) =>
              const MainNavigationScaffold(initialIndex: 2),
          '/health': (context) => const AuthGuard(
            routeName: '/health',
            child: MainNavigationScaffold(initialIndex: 3),
          ),
          '/ai-care': (context) => const AuthGuard(
            routeName: '/ai-care',
            child: MainNavigationScaffold(initialIndex: 4),
          ),
          '/profile': (context) =>
              const AuthGuard(routeName: '/profile', child: ProfileScreen()),
          '/settings': (context) =>
              const AuthGuard(routeName: '/settings', child: SettingsScreen()),
          '/sos': (context) => const SosEmergencyScreen(),
          '/calorie-scanner': (context) => const AuthGuard(
            routeName: '/calorie-scanner',
            child: CalorieScannerScreen(),
          ),
          '/policies': (context) {
            final args =
                ModalRoute.of(context)?.settings.arguments
                    as Map<String, dynamic>?;
            final initialTab = args?['initialTab'] as int? ?? 0;
            return PolicyViewerScreen(initialTab: initialTab);
          },
          '/login': (context) => const GuestGuard(child: SignInScreen()),
          '/partner-login': (context) =>
              const GuestGuard(child: PartnerSignInScreen()),
          '/partner-register': (context) =>
              const GuestGuard(child: PartnerSignUpScreen()),
          '/register': (context) =>
              const GuestGuard(child: CreateAccountScreen()),
          '/change-password': (context) => const AuthGuard(
            routeName: '/change-password',
            child: ChangePasswordScreen(),
          ),
        },
        onGenerateRoute: (settings) {
          final match = RegExp(r'^/health-summary/([^/]+)$').firstMatch(settings.name ?? '');
          if (match == null) return null;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => HealthSummaryShareScreen(token: match.group(1)!),
          );
        },
        ),
      ),
    );
  }
}
