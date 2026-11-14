import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/screens/onboarding_screen.dart';

void main() {
  testWidgets('native onboarding continues to local setup without auth', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: const OnboardingScreen(),
        routes: {
          '/health-onboarding': (_) =>
              const Scaffold(body: Text('LOCAL HEALTH SETUP')),
          '/register': (_) =>
              const Scaffold(body: Text('ACCOUNT REGISTRATION')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsNothing);
    expect(find.text('certified midwives and OB-GYNs'), findsNothing);
    await tester.drag(find.byType(PageView), const Offset(-700, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-700, 0));
    await tester.pumpAndSettle();

    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('LOCAL HEALTH SETUP'), findsOneWidget);
    expect(find.text('ACCOUNT REGISTRATION'), findsNothing);
  });
}
