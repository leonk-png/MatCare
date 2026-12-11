import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_2/screens/ai_care_screen.dart';
import 'package:flutter_application_2/screens/auth/auth_unavailable_screen.dart';
import 'package:flutter_application_2/screens/health_screen.dart';
import 'package:flutter_application_2/screens/home_screen.dart';
import 'package:flutter_application_2/screens/journey_screen.dart';
import 'package:flutter_application_2/screens/main_navigation_scaffold.dart';
import 'package:flutter_application_2/screens/onboarding_screen.dart';
import 'package:flutter_application_2/services/ai_assistant_service.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';
import 'package:flutter_application_2/theme/app_theme.dart';
import 'package:flutter_application_2/utils/responsive.dart';
import 'package:flutter_application_2/widgets/matcare_bottom_navigation.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    ClerkAuthService.overrideIsAvailable = false;
  });

  tearDown(() {
    ClerkAuthService.overrideIsAvailable = null;
  });

  test('Responsive.ofWidth classifies all 6 viewport breakpoints', () {
    expect(Responsive.ofWidth(320), ScreenSizeClass.smallMobile);
    expect(Responsive.ofWidth(375), ScreenSizeClass.smallMobile);
    expect(Responsive.ofWidth(376), ScreenSizeClass.standardMobile);
    expect(Responsive.ofWidth(480), ScreenSizeClass.standardMobile);
    expect(Responsive.ofWidth(481), ScreenSizeClass.largeMobile);
    expect(Responsive.ofWidth(767), ScreenSizeClass.largeMobile);
    expect(Responsive.ofWidth(768), ScreenSizeClass.tablet);
    expect(Responsive.ofWidth(1024), ScreenSizeClass.tablet);
    expect(Responsive.ofWidth(1025), ScreenSizeClass.laptop);
    expect(Responsive.ofWidth(1440), ScreenSizeClass.laptop);
    expect(Responsive.ofWidth(1441), ScreenSizeClass.largeDesktop);
  });

  for (final size in const [
    Size(320, 640),
    Size(375, 812),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    testWidgets(
      'MainNavigationScaffold adapts navigation for ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: MatCareTheme.lightTheme,
            home: const MainNavigationScaffold(),
          ),
        );
        for (int i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        if (size.width <= 767) {
          expect(find.byType(MatCareBottomNavigation), findsOneWidget);
          expect(find.byType(NavigationRail), findsNothing);
        } else {
          expect(find.byType(NavigationRail), findsOneWidget);
          expect(find.byType(MatCareBottomNavigation), findsNothing);
          final rail = tester.widget<NavigationRail>(
            find.byType(NavigationRail),
          );
          expect(rail.extended, size.width >= 1025);
        }

        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final size in const [
    Size(320, 640),
    Size(375, 812),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    testWidgets(
      'Core screens render without overflow at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final screen in [
          const HomeScreen(),
          const Scaffold(body: TrackerScreen()),
          const HealthScreen(),
          const AuthUnavailableScreen(),
          const OnboardingScreen(),
        ]) {
          await tester.pumpWidget(
            MaterialApp(theme: MatCareTheme.lightTheme, home: screen),
          );
          for (int i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(tester.takeException(), isNull);
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: MatCareTheme.lightTheme,
            home: AiCareScreen(service: const DemoAiAssistantService()),
          ),
        );
        for (int i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
