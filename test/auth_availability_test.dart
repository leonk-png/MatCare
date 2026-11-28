import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/screens/auth/create_account_screen.dart';
import 'package:flutter_application_2/screens/auth/sign_in_screen.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';

void main() {
  test(
    'account creation stays disabled when disabled by configuration',
    () async {
      ClerkAuthService.overrideIsAvailable = false;
      addTearDown(() => ClerkAuthService.overrideIsAvailable = null);

      expect(ClerkAuthService.isSignUpAvailable, isFalse);
      expect(ClerkAuthService.isAccountDeletionEnabled, isFalse);
      await expectLater(
        ClerkAuthService().signUp(
          email: 'test@example.com',
          password: 'not-a-real-password',
          name: 'Test User',
        ),
        throwsA(isA<StateError>()),
      );
      expect(ClerkAuthService.isGoogleEnabled, isFalse);
      expect(ClerkAuthService.isAppleEnabled, isFalse);
      await expectLater(
        ClerkAuthService().signInSocial(provider: 'google', callbackURL: '/'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        ClerkAuthService().deleteAccount(),
        throwsA(isA<StateError>()),
      );
    },
  );

  test('authentication functions are available and supported on mobile', () {
    expect(ClerkAuthService.isSupported, isTrue);
    expect(ClerkAuthService.isAvailable, isTrue);
    expect(ClerkAuthService.isSignUpAvailable, isTrue);
    expect(ClerkAuthService.isAccountDeletionEnabled, isTrue);
    expect(ClerkAuthService.isGoogleEnabled, isTrue);
    expect(ClerkAuthService.isAppleEnabled, isTrue);
  });

  for (final entry in <(String, Widget, String, bool)>[
    ('sign-in', const SignInScreen(), 'Welcome back', false),
    (
      'registration',
      const CreateAccountScreen(),
      'A little care starts here',
      false,
    ),
  ]) {
    testWidgets('unsupported ${entry.$1} screen stays visible', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: entry.$2,
          routes: {
            '/health-onboarding': (_) =>
                const Scaffold(body: Text('LOCAL HEALTH SETUP')),
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(entry.$3), findsOneWidget);
      expect(find.byType(TextFormField), findsWidgets);
      expect(
        find.text('Continue with on-device setup'),
        entry.$4 ? findsOneWidget : findsNothing,
      );
    });
  }
}
