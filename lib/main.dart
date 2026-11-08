import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_localizations.dart';
import 'services/locale_controller.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/sign_in_screen.dart';
import 'screens/auth/create_account_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/onboarding/health_onboarding_screen.dart';
import 'screens/main_navigation_scaffold.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/sos_emergency_screen.dart';
import 'services/matcare_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force portrait orientation for onboarding and primary usage.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await matCareLocaleController.load();
  await MatCareNotificationService.instance.initialize();

  runApp(const MatCareApp());
}

class MatCareApp extends StatelessWidget {
  const MatCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: matCareLocaleController,
      builder: (context, locale, _) => MaterialApp(
        navigatorKey: matCareNavigatorKey,
        title: 'MatCare',
        debugShowCheckedModeBanner: false,
        theme: MatCareTheme.themeData,
        darkTheme: MatCareTheme.themeData,
        themeMode: ThemeMode.dark,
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
          '/onboarding': (context) => const OnboardingScreen(),
          '/health-onboarding': (context) => const HealthOnboardingScreen(),
          '/home': (context) => const MainNavigationScaffold(initialIndex: 0),
          '/journey': (context) =>
              const MainNavigationScaffold(initialIndex: 1),
          '/find-care': (context) =>
              const MainNavigationScaffold(initialIndex: 2),
          '/health': (context) => const MainNavigationScaffold(initialIndex: 3),
          '/ai-care': (context) =>
              const MainNavigationScaffold(initialIndex: 4),
          '/profile': (context) => const ProfileScreen(),
          '/settings': (context) => const SettingsScreen(),
          '/sos': (context) => const SosEmergencyScreen(),
          '/login': (context) => const SignInScreen(),
          '/register': (context) => const CreateAccountScreen(),
        },
      ),
    );
  }
}
